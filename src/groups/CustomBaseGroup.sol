// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.24;

import "./CustomBaseTreasury.sol";
import "./CustomBaseMintHandler.sol";
import "./TieredMintPolicy.sol";
import "./Interfaces.sol";

/**
 * @title Custom Base Group
 * @notice A base contract for Circles Hub v2 group creation with custom mint policies
 * @dev Replicates BaseGroup functionality but uses TieredMintPolicy instead of BASE_MINT_POLICY
 */
contract CustomBaseGroup {
    // Errors
    error OnlyOwner();
    error OnlyOwnerOrService();
    error InvalidCallingParameters();
    error MaxConditionsActive();
    error MembershipCheckFailed(address member, address failedCondition);

    // Events
    event OwnerUpdated(address indexed owner);
    event ServiceUpdated(address indexed newService);
    event FeeCollectionUpdated(address indexed feeCollection);
    event MembershipConditionEnabled(address indexed condition, bool enabled);

    // Constants
    IHub public constant HUB = IHub(0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8);
    ILiftERC20 public constant LIFT_ERC20 = ILiftERC20(0x5F99a795dD2743C36D63511f0D4bc667e6d3cDB5);
    INameRegistry public constant NAME_REGISTRY = INameRegistry(0xA27566fD89162cC3D40Cb59c87AAaA49B85F3474);
    
    uint256 public constant MAX_CONDITIONS = 10;

    // Immutable contracts deployed during construction
    CustomBaseTreasury public immutable BASE_TREASURY;
    CustomBaseMintHandler public immutable BASE_MINT_HANDLER;
    TieredMintPolicy public immutable TIERED_MINT_POLICY;

    // State
    address public owner;
    address public service;
    address public feeCollection;
    address[] public membershipConditions;

    // Modifiers
    modifier onlyOwner() {
        if (msg.sender != owner) revert OnlyOwner();
        _;
    }

    modifier onlyOwnerOrService() {
        if (msg.sender != owner && msg.sender != service) revert OnlyOwnerOrService();
        _;
    }

    /**
     * @notice Deploys a new CustomBaseGroup with treasury, mint handler, and custom mint policy
     * @param _owner The address to assign as the owner of the group
     * @param _service The address for the service role
     * @param _feeCollection The address for fee collection
     * @param _initialConditions Array of membership condition contract addresses
     * @param _name The name for the group
     * @param _symbol The symbol for the group
     * @param _metadataDigest The IPFS or other off-chain data digest
     * @param _memberTiers Array of tier levels for initial members (tier 1 = 1 CRC max, etc.)
     * @param _initialMembers Array of initial member addresses
     */
    constructor(
        address _owner,
        address _service,
        address _feeCollection,
        address[] memory _initialConditions,
        string memory _name,
        string memory _symbol,
        bytes32 _metadataDigest,
        uint256[] memory _memberTiers,
        address[] memory _initialMembers
    ) {
        if (_owner == address(0)) revert InvalidCallingParameters();
        
        _setOwner(_owner);
        _setService(_service);
        _setFeeCollection(_feeCollection);

        // Set initial membership conditions
        for (uint256 i; i < _initialConditions.length;) {
            _addMembershipCondition(_initialConditions[i]);
            unchecked { ++i; }
        }

        // Deploy the custom mint policy
        TIERED_MINT_POLICY = new TieredMintPolicy();
        
        // Initialize the mint policy for this group
        TIERED_MINT_POLICY.initializeGroup(address(this));
        
        // Set initial member tiers if provided
        if (_initialMembers.length > 0) {
            require(_initialMembers.length == _memberTiers.length, "Members and tiers length mismatch");
            TIERED_MINT_POLICY.setMemberTiersBatch(address(this), _initialMembers, _memberTiers);
        }

        // Deploy the treasury for this group
        BASE_TREASURY = new CustomBaseTreasury(
            address(HUB),
            address(NAME_REGISTRY),
            address(this),
            _name,
            _metadataDigest
        );

        // Register the group in the Hub with our custom mint policy and the newly deployed treasury
        HUB.registerCustomGroup(
            address(TIERED_MINT_POLICY),
            address(BASE_TREASURY),
            _name,
            _symbol,
            _metadataDigest
        );

        // Register a short name for this group in the Name Registry
        try NAME_REGISTRY.registerShortName{gas: 250_000}() {} catch {}

        // Deploy ERC20s for the group via the LIFT_ERC20 contract
        address demurrage = LIFT_ERC20.ensureERC20(address(this), uint8(0));
        address inflationary = LIFT_ERC20.ensureERC20(address(this), uint8(1));

        // Deploy the base mint handler, which mirrors group trust
        BASE_MINT_HANDLER = new CustomBaseMintHandler(
            address(HUB),
            address(NAME_REGISTRY),
            address(this),
            demurrage,
            inflationary,
            _name,
            _metadataDigest
        );
    }

    // External functions (same as BaseGroup)
    function setOwner(address _owner) external onlyOwner {
        _setOwner(_owner);
    }

    function setService(address _service) external onlyOwner {
        if (_service == address(0)) revert InvalidCallingParameters();
        _setService(_service);
    }

    function setFeeCollection(address _feeCollection) external onlyOwner {
        if (_feeCollection == address(0)) revert InvalidCallingParameters();
        _setFeeCollection(_feeCollection);
    }

    function setMembershipCondition(address _condition, bool _enabled) external onlyOwner {
        if (_enabled) {
            _addMembershipCondition(_condition);
        } else {
            _removeMembershipCondition(_condition);
        }
        emit MembershipConditionEnabled(_condition, _enabled);
    }

    function trust(address _trustReceiver, uint96 _expiry) external onlyOwner {
        _trust(_trustReceiver, _expiry);
    }

    function trustBatchWithConditions(address[] memory _members, uint96 _expiry) public virtual onlyOwnerOrService {
        bool doTrust = _expiry >= block.timestamp;
        address member;
        
        for (uint256 i; i < _members.length;) {
            member = _members[i];
            if (doTrust) {
                (bool passed, address failedCondition) = _checkMembershipConditions(member);
                if (!passed) {
                    revert MembershipCheckFailed(member, failedCondition);
                }
                _trust(member, _expiry);
            } else {
                // If expiry is in the past, we only untrust members that are currently trusted
                if (HUB.isTrusted(address(this), member)) {
                    _trust(member, _expiry);
                }
            }
            unchecked { ++i; }
        }
    }

    function updateMetadataDigest(bytes32 _metadataDigest) external onlyOwner {
        NAME_REGISTRY.updateMetadataDigest(_metadataDigest);
        BASE_TREASURY.updateMetadataDigest(_metadataDigest);
        BASE_MINT_HANDLER.updateMetadataDigest(_metadataDigest);
    }

    function registerShortNameWithNonce(uint256 _nonce) external onlyOwner {
        NAME_REGISTRY.registerShortNameWithNonce(_nonce);
    }

    // Custom functions for managing member tiers
    function setMemberTier(address _member, uint256 _tier) external onlyOwner {
        TIERED_MINT_POLICY.setMemberTier(address(this), _member, _tier);
    }

    function setMemberTiersBatch(address[] memory _members, uint256[] memory _tiers) external onlyOwner {
        TIERED_MINT_POLICY.setMemberTiersBatch(address(this), _members, _tiers);
    }

    function getMemberInfo(address _member) external view returns (uint256 tier, uint256 totalUsed, uint256 totalLimit, uint256 totalRemaining) {
        return TIERED_MINT_POLICY.getMemberInfo(address(this), _member);
    }

    function getMemberInfoInCRC(address _member) external view returns (uint256 tier, uint256 totalUsedCRC, uint256 totalLimitCRC, uint256 totalRemainingCRC) {
        return TIERED_MINT_POLICY.getMemberInfoInCRC(address(this), _member);
    }

    // View functions
    function getMembershipConditions() external view returns (address[] memory) {
        return membershipConditions;
    }

    // Internal functions (same as BaseGroup)
    function _setOwner(address _owner) internal {
        owner = _owner;
        emit OwnerUpdated(_owner);
    }

    function _setService(address _service) internal {
        service = _service;
        emit ServiceUpdated(_service);
    }

    function _setFeeCollection(address _feeCollection) internal {
        feeCollection = _feeCollection;
        emit FeeCollectionUpdated(_feeCollection);
    }

    function _addMembershipCondition(address _condition) internal {
        if (_condition == address(0)) return;
        
        uint256 length = membershipConditions.length;
        if (length >= MAX_CONDITIONS) revert MaxConditionsActive();
        
        for (uint256 i; i < length;) {
            if (membershipConditions[i] == _condition) {
                return; // Avoid double entry
            }
            unchecked { ++i; }
        }
        membershipConditions.push(_condition);
    }

    function _removeMembershipCondition(address _condition) internal {
        if (_condition == address(0)) return;
        
        uint256 length = membershipConditions.length;
        for (uint256 i; i < length;) {
            if (membershipConditions[i] == _condition) {
                if (i != length - 1) {
                    membershipConditions[i] = membershipConditions[length - 1];
                }
                membershipConditions.pop();
                return;
            }
            unchecked { ++i; }
        }
    }

    function _trust(address _trustReceiver, uint96 _expiry) internal {
        HUB.trust(_trustReceiver, _expiry);
        BASE_MINT_HANDLER.mirrorTrust(_trustReceiver, _expiry);
    }

    function _checkMembershipConditions(address _avatar) internal returns (bool, address) {
        uint256 length = membershipConditions.length;
        for (uint256 i; i < length;) {
            if (!IMembershipCondition(membershipConditions[i]).passesMembershipCondition(_avatar)) {
                return (false, membershipConditions[i]);
            }
            unchecked { ++i; }
        }
        return (true, address(0));
    }
}
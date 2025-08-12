// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.24;

import "./IMintPolicy.sol";
import "./Definitions.sol";

/**
 * @title TieredMintPolicy
 * @notice A simple tier-based mint policy where tier number = max CRC mintable
 * @dev Tier 1 = 1 CRC max, Tier 10 = 10 CRC max, Tier 10000 = 10000 CRC max, etc.
 */
contract TieredMintPolicy is IMintPolicy {
    // Events
    event MemberTierSet(address indexed group, address indexed member, uint256 tier);
    event MintExecuted(address indexed minter, address indexed group, uint256 amount, uint256 totalUsed);

    // Structs
    struct MemberData {
        uint256 tier;          // Member's tier (1 = 1 CRC max, 10 = 10 CRC max, etc.)
        uint256 totalUsed;     // Total amount used lifetime in wei
    }

    // State variables
    mapping(address => address) public groupOwners;                    // group => owner
    mapping(address => mapping(address => MemberData)) public memberData; // group => member => data

    // Modifiers
    modifier onlyGroupOwner(address _group) {
        require(groupOwners[_group] == msg.sender, "TieredMintPolicy: Not group owner");
        _;
    }

    /**
     * @notice Initialize the policy for a group
     * @param _group The group address
     */
    function initializeGroup(address _group) external {
        require(groupOwners[_group] == address(0), "TieredMintPolicy: Group already initialized");
        groupOwners[_group] = msg.sender;
    }

    /**
     * @notice Set member tier (tier number = max CRC mintable)
     * @param _group The group address
     * @param _member The member address
     * @param _tier The tier level (1 = 1 CRC max, 10 = 10 CRC max, etc.)
     */
    function setMemberTier(
        address _group,
        address _member,
        uint256 _tier
    ) external onlyGroupOwner(_group) {
        require(_tier > 0, "TieredMintPolicy: Tier must be positive");
        
        memberData[_group][_member].tier = _tier;
        emit MemberTierSet(_group, _member, _tier);
    }

    /**
     * @notice Set multiple member tiers in batch
     * @param _group The group address
     * @param _members Array of member addresses
     * @param _tiers Array of tier levels to assign
     */
    function setMemberTiersBatch(
        address _group,
        address[] calldata _members,
        uint256[] calldata _tiers
    ) external onlyGroupOwner(_group) {
        require(_members.length == _tiers.length, "TieredMintPolicy: Array length mismatch");
        
        for (uint256 i = 0; i < _members.length; i++) {
            require(_tiers[i] > 0, "TieredMintPolicy: Tier must be positive");
            memberData[_group][_members[i]].tier = _tiers[i];
            emit MemberTierSet(_group, _members[i], _tiers[i]);
        }
    }

    /**
     * @notice Check if a mint is allowed and update usage
     * @param _minter The address attempting to mint
     * @param _group The group address
     * @param _amounts Array of amounts being minted
     */
    function beforeMintPolicy(
        address _minter,
        address _group,
        uint256[] calldata, /*_collateral*/
        uint256[] calldata _amounts,
        bytes calldata /*_data*/
    ) external override returns (bool) {
        // Calculate total amount being minted
        uint256 totalAmount = 0;
        for (uint256 i = 0; i < _amounts.length; i++) {
            totalAmount += _amounts[i];
        }

        // Get member data
        MemberData storage member = memberData[_group][_minter];
        
        // Check if member has a tier set
        if (member.tier == 0) {
            return false; // No tier set = no access
        }

        // Calculate tier limit in wei (tier * 1e18)
        uint256 tierLimitWei = member.tier * 1e18;

        // Check tier limit
        if (member.totalUsed + totalAmount > tierLimitWei) {
            return false; // Tier limit exceeded
        }

        // Update usage
        member.totalUsed += totalAmount;

        emit MintExecuted(_minter, _group, totalAmount, member.totalUsed);
        
        return true;
    }

    /**
     * @notice Simple burn policy that always returns true
     */
    function beforeBurnPolicy(
        address, /*_burner*/
        address, /*_group*/
        uint256, /*_value*/
        bytes calldata /*_data*/
    ) external pure override returns (bool) {
        return true;
    }

    /**
     * @notice Simple redeem policy that returns the redemption as requested
     */
    function beforeRedeemPolicy(
        address, /*_operator*/
        address, /*_redeemer*/
        address, /*_group*/
        uint256, /*_value*/
        bytes calldata _data
    )
        external
        pure
        override
        returns (
            uint256[] memory _ids,
            uint256[] memory _values,
            uint256[] memory _burnIds,
            uint256[] memory _burnValues
        )
    {
        // Use the same logic as BaseMintPolicy
        BaseMintPolicyDefinitions.BaseRedemptionPolicy memory redemption =
            abi.decode(_data, (BaseMintPolicyDefinitions.BaseRedemptionPolicy));

        _burnIds = new uint256[](0);
        _burnValues = new uint256[](0);

        return (redemption.redemptionIds, redemption.redemptionValues, _burnIds, _burnValues);
    }

    // View functions for frontend integration
    
    /**
     * @notice Get member information
     */
    function getMemberInfo(address _group, address _member) 
        external 
        view 
        returns (
            uint256 tier,
            uint256 totalUsed,
            uint256 totalLimit,
            uint256 totalRemaining
        ) 
    {
        MemberData storage member = memberData[_group][_member];
        tier = member.tier;
        totalUsed = member.totalUsed;
        totalLimit = member.tier * 1e18; // tier * 1e18 = limit in wei
        totalRemaining = totalLimit > totalUsed ? totalLimit - totalUsed : 0;
    }

    /**
     * @notice Get member information in CRC units (for easier frontend display)
     */
    function getMemberInfoInCRC(address _group, address _member) 
        external 
        view 
        returns (
            uint256 tier,
            uint256 totalUsedCRC,
            uint256 totalLimitCRC,
            uint256 totalRemainingCRC
        ) 
    {
        MemberData storage member = memberData[_group][_member];
        tier = member.tier;
        totalUsedCRC = member.totalUsed / 1e18;
        totalLimitCRC = member.tier; // tier number = CRC limit
        totalRemainingCRC = member.tier > totalUsedCRC ? member.tier - totalUsedCRC : 0;
    }
}
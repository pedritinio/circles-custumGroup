// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.24;

import "@openzeppelin/contracts/token/ERC1155/utils/ERC1155Holder.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "./Interfaces.sol";

/**
 * @title Custom Base Mint Handler
 * @notice Manages the conversion of ERC1155 tokens into group Circles for custom groups
 * @dev Replicates BaseMintHandler functionality for custom groups
 */
contract CustomBaseMintHandler is ERC1155Holder {
    // Errors
    error OnlyHub();
    error OnlyGroup();
    error LogicAssertion();
    error ReceivedZeroAmount();
    error ConversionOngoing();

    // Events
    event ConversionInitiated(address indexed beneficiary, uint256 indexed amount, uint256 indexed tokenType);
    event ConversionCleared();
    event ReturnedMintedGroupCircles(address indexed beneficiary, uint256 indexed amount, uint256 indexed tokenType);

    // Constants
    bytes32 internal constant CONVERSION_SLOT = 0xfb747a744f99e39f75c6fc4a40ae1e72605f4d4a2aa65e5e3d29e889d7f5061b;
    bytes32 internal constant BENEFICIARY_SLOT = 0x6136adcd727e05279d0beb0b97407672abc1607384d66aec4a65a09daa5bba68;
    bytes32 internal constant TOKEN_TYPE_SLOT = 0xcda71533cdfa11dcfe861dbfa38b956c85d855f8e75c6728c650ac844f4fd47e;
    
    bytes32 public constant TYPE_INFLATIONARY = 0x9d28938b56c0e8aae8dd05e12461cbabf8f699236c3fd7c54c7d3bb9fb443ed2;
    bytes32 public constant TYPE_DEMURRAGE = 0xf3f5858942140fd2894eeb8b74cd0ed72d24fc6675d352a2884b1be2f32256fe;

    IHub public immutable HUB;
    INameRegistry public immutable NAME_REGISTRY;
    address public immutable GROUP;
    uint256 public immutable GROUP_ID;
    address public immutable DEMURRAGE;
    address public immutable INFLATIONARY;

    // Modifiers
    modifier onlyHub() {
        if (msg.sender != address(HUB)) revert OnlyHub();
        _;
    }

    modifier onlyGroup() {
        if (msg.sender != address(GROUP)) revert OnlyGroup();
        _;
    }

    /**
     * @notice Deploys the CustomBaseMintHandler for a given group
     * @param _hub The address of the Circles v2 Hub contract
     * @param _nameRegistry The address of the NameRegistry contract
     * @param _group The address of the Group contract
     * @param _demurrage The address of the specialized ERC20 demurrage token
     * @param _inflationary The address of the specialized ERC20 inflationary token
     * @param _groupName The name of the group used for identification
     * @param _metadataDigest The IPFS or other off-chain data digest
     */
    constructor(
        address _hub,
        address _nameRegistry,
        address _group,
        address _demurrage,
        address _inflationary,
        string memory _groupName,
        bytes32 _metadataDigest
    ) {
        HUB = IHub(_hub);
        NAME_REGISTRY = INameRegistry(_nameRegistry);
        GROUP = _group;
        GROUP_ID = uint256(uint160(_group));
        DEMURRAGE = _demurrage;
        INFLATIONARY = _inflationary;

        string memory mintHandlerName = string.concat(_groupName, "-mint-handler");
        HUB.registerOrganization(mintHandlerName, _metadataDigest);
    }

    /**
     * @notice Mirrors trust relationships from the Group to this handler
     * @param _trustReceiver The address that the Group trusts
     * @param _expiry The expiry time until which the trust remains valid
     */
    function mirrorTrust(address _trustReceiver, uint96 _expiry) external onlyGroup {
        HUB.trust(_trustReceiver, _expiry);
    }

    /**
     * @notice Updates the metadata digest for this organization
     * @param _metadataDigest The new off-chain metadata digest
     */
    function updateMetadataDigest(bytes32 _metadataDigest) external onlyGroup {
        NAME_REGISTRY.updateMetadataDigest(_metadataDigest);
    }

    /**
     * @notice Handles the receipt of a single ERC1155 token type
     * @param _from The address that previously owned the token
     * @param _id The ID of the token being transferred
     * @param _value The amount of tokens being transferred
     * @param _data Additional data for token type specification
     * @return The selector to confirm acceptance of the ERC1155 transfer
     */
    function onERC1155Received(
        address,
        address _from,
        uint256 _id,
        uint256 _value,
        bytes memory _data
    ) public virtual override onlyHub returns (bytes4) {
        if (_from == address(0)) {
            // Check transient storage to see if we are expecting a return
            (uint256 ongoingConversion, address beneficiary, uint256 tokenType) = _expectingConversionReturn();
            
            // Group CRC were minted here
            if (ongoingConversion == _value && _id == GROUP_ID) {
                _clearConversion();
                
                if (tokenType == 0) {
                    // Return the freshly minted gCRC to the beneficiary
                    HUB.safeTransferFrom(address(this), beneficiary, GROUP_ID, ongoingConversion, _data);
                } else {
                    // Demurrage or inflationary
                    address token = tokenType == 1 ? DEMURRAGE : INFLATIONARY;
                    uint256 balanceBefore = IERC20(token).balanceOf(address(this));
                    
                    // Wrap ERC1155 into ERC20
                    HUB.wrap(GROUP, ongoingConversion, uint8(tokenType - 1));
                    ongoingConversion = IERC20(token).balanceOf(address(this)) - balanceBefore;
                    IERC20(token).transfer(beneficiary, ongoingConversion);
                }
                
                emit ReturnedMintedGroupCircles(beneficiary, ongoingConversion, tokenType);
                return this.onERC1155Received.selector;
            } else {
                // Unexpected gCRC mint
                revert LogicAssertion();
            }
        }

        // From is not zero (i.e. not minted)
        // Set our expectation lock (reverts if already ongoing or _value is zero)
        _initiateConversion(_from, _value, _data);

        // Assume any token received to be an attempt to mint gCRC
        address[] memory collateralAvatars = new address[](1);
        uint256[] memory amounts = new uint256[](1);
        
        // Safely cast because ids received from hub
        collateralAvatars[0] = address(uint160(_id));
        amounts[0] = _value;

        // Initiate groupMint (which will call back, but expectation lock is set)
        HUB.groupMint(GROUP, collateralAvatars, amounts, _data);
        
        return this.onERC1155Received.selector;
    }

    /**
     * @notice Handles the receipt of multiple ERC1155 token types at once
     * @param _from The address that previously owned the tokens
     * @param _ids An array containing IDs of each token being transferred
     * @param _values An array containing amounts of each token being transferred
     * @param _data Additional data for token type specification
     * @return The selector to confirm acceptance of the ERC1155 batch transfer
     */
    function onERC1155BatchReceived(
        address,
        address _from,
        uint256[] memory _ids,
        uint256[] memory _values,
        bytes memory _data
    ) public virtual override onlyHub returns (bytes4) {
        // It should be impossible that Circles get minted here (as batch)
        if (_from == address(0)) revert LogicAssertion();

        // Early revert on arrays length mismatch
        if (_ids.length != _values.length) revert LogicAssertion();

        // Cast _ids to addresses and sum the _values
        uint256 totalValue;
        address[] memory collateralAvatars = new address[](_ids.length);
        for (uint256 i; i < _ids.length;) {
            totalValue += _values[i];
            // Confidently cast to address, as ids are given by hub
            collateralAvatars[i] = address(uint160(_ids[i]));
            unchecked { ++i; }
        }

        // Enable the lock (reverts if already ongoing or totalValue is zero)
        _initiateConversion(_from, totalValue, _data);

        // Attempt group mint (reverts if collateral is invalid or custom mint policy)
        HUB.groupMint(GROUP, collateralAvatars, _values, _data);

        return this.onERC1155BatchReceived.selector;
    }

    /**
     * @notice Initiates a conversion process by storing the amount in transient storage
     * @param _beneficiary The address to which the minted tokens will be returned
     * @param _amount The amount to convert — must be non-zero
     * @param _data Additional data that may contain token type indication
     */
    function _initiateConversion(address _beneficiary, uint256 _amount, bytes memory _data) internal {
        bytes32 errorReceivedZero = ReceivedZeroAmount.selector;
        bytes32 errorConversionOngoing = ConversionOngoing.selector;
        uint256 tokenType;

        assembly {
            // Revert if amount is zero
            if iszero(_amount) {
                mstore(0, errorReceivedZero)
                revert(0, 0x04)
            }

            // Load any existing conversion amount from transient storage
            switch tload(CONVERSION_SLOT)
            // Store the new conversion amount, beneficiary and token type in transient storage
            case 0 {
                tstore(CONVERSION_SLOT, _amount)
                tstore(BENEFICIARY_SLOT, _beneficiary)
                
                if gt(mload(_data), 0x1f) {
                    switch mload(add(_data, 0x20))
                    // TYPE_DEMURRAGE
                    case 0xf3f5858942140fd2894eeb8b74cd0ed72d24fc6675d352a2884b1be2f32256fe {
                        tokenType := 0x01
                        tstore(TOKEN_TYPE_SLOT, tokenType)
                    }
                    // TYPE_INFLATIONARY
                    case 0x9d28938b56c0e8aae8dd05e12461cbabf8f699236c3fd7c54c7d3bb9fb443ed2 {
                        tokenType := 0x02
                        tstore(TOKEN_TYPE_SLOT, tokenType)
                    }
                }
            }
            // Revert if there is already an ongoing conversion
            default {
                mstore(0, errorConversionOngoing)
                revert(0, 0x04)
            }
        }

        emit ConversionInitiated(_beneficiary, _amount, tokenType);
    }

    /**
     * @notice Reads the current conversion data from transient storage
     * @return ongoingConversion The amount of the ongoing conversion
     * @return beneficiary The address of the beneficiary
     * @return tokenType The requested token type
     */
    function _expectingConversionReturn()
        internal
        view
        returns (uint256 ongoingConversion, address beneficiary, uint256 tokenType)
    {
        assembly {
            ongoingConversion := tload(CONVERSION_SLOT)
            beneficiary := tload(BENEFICIARY_SLOT)
            tokenType := tload(TOKEN_TYPE_SLOT)
        }
    }

    /**
     * @notice Clears the ongoing conversion from transient storage
     */
    function _clearConversion() internal {
        assembly {
            tstore(CONVERSION_SLOT, 0)
            tstore(BENEFICIARY_SLOT, 0)
            tstore(TOKEN_TYPE_SLOT, 0)
        }
        emit ConversionCleared();
    }
}
// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.24;

import "@openzeppelin/contracts/token/ERC1155/utils/ERC1155Holder.sol";
import "./Interfaces.sol";

/**
 * @title Custom Base Treasury
 * @notice A treasury contract that holds and manages ERC1155 tokens for a custom group
 * @dev Replicates BaseTreasury functionality for custom groups
 */
contract CustomBaseTreasury is ERC1155Holder {
    // Errors
    error OnlyHub();
    error OnlyGroup();
    error CollateralIsNotTrustedByGroup();

    // Constants
    IHub public immutable HUB;
    INameRegistry public immutable NAME_REGISTRY;
    address public immutable GROUP;

    // Modifiers
    modifier onlyHub() {
        if (msg.sender != address(HUB)) revert OnlyHub();
        _;
    }

    /**
     * @notice Deploys a new CustomBaseTreasury and registers it as an organization
     * @param _hub The address of the Hub contract
     * @param _nameRegistry The address of the NameRegistry contract
     * @param _group The address of the group for this treasury
     * @param _groupName The human-readable name of the group
     * @param _metadataDigest The IPFS or other off-chain data digest
     */
    constructor(
        address _hub,
        address _nameRegistry,
        address _group,
        string memory _groupName,
        bytes32 _metadataDigest
    ) {
        HUB = IHub(_hub);
        NAME_REGISTRY = INameRegistry(_nameRegistry);
        GROUP = _group;

        string memory treasuryName = string.concat(_groupName, "-treasury");
        HUB.registerOrganization(treasuryName, _metadataDigest);
        HUB.trust(_group, type(uint96).max);
    }

    /**
     * @notice Burns all ERC1155 Group id tokens balance held by this treasury
     */
    function burn() public {
        uint256 id = uint256(uint160(GROUP));
        uint256 amount = HUB.balanceOf(address(this), id);
        if (amount > 0) HUB.burn(id, amount, "");
    }

    /**
     * @notice Updates the metadata digest for this organization in the Name Registry
     * @param _metadataDigest The new off-chain metadata digest
     */
    function updateMetadataDigest(bytes32 _metadataDigest) external {
        if (msg.sender != GROUP) revert OnlyGroup();
        NAME_REGISTRY.updateMetadataDigest(_metadataDigest);
    }

    /**
     * @notice Handles the receipt of a single ERC1155 token id
     * @param _id The ID of the token being transferred
     * @return A bytes4 constant indicating success
     */
    function onERC1155Received(
        address,
        address,
        uint256 _id,
        uint256,
        bytes memory
    ) public virtual override onlyHub returns (bytes4) {
        uint256[] memory _ids = new uint256[](1);
        _ids[0] = _id;
        _verifyGroupTrusts(_ids);
        burn();
        return this.onERC1155Received.selector;
    }

    /**
     * @notice Handles the receipt of multiple ERC1155 token ids in a single batch transfer
     * @param _ids An array containing IDs of each token being transferred
     * @return A bytes4 constant indicating success
     */
    function onERC1155BatchReceived(
        address,
        address,
        uint256[] memory _ids,
        uint256[] memory,
        bytes memory
    ) public virtual override onlyHub returns (bytes4) {
        _verifyGroupTrusts(_ids);
        burn();
        return this.onERC1155BatchReceived.selector;
    }

    /**
     * @notice Verifies that all token IDs in `_ids` are trusted by the group
     * @param _ids An array of ERC1155 token IDs to be checked
     */
    function _verifyGroupTrusts(uint256[] memory _ids) internal {
        for (uint256 i; i < _ids.length;) {
            if (!HUB.isTrusted(GROUP, address(uint160(_ids[i])))) {
                revert CollateralIsNotTrustedByGroup();
            }
            unchecked { ++i; }
        }
    }
}
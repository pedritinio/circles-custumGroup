// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.24;

import "./TieredMintPolicy.sol";
import "./CustomBaseTreasury.sol";
import "./CustomBaseMintHandler.sol";
import "./CustomBaseGroup.sol";

/**
 * @title Custom Group Factory
 * @notice Factory contract to create complete groups with custom mint policies
 * @dev Replicates BaseGroupFactory functionality but allows custom mint policies
 */
contract CustomGroupFactory {
    // Events
    event CustomGroupCreated(
        address indexed group,
        address indexed owner,
        address indexed mintHandler,
        address treasury
    );

    // Error
    error MaxNameLength19();

    // State
    mapping(address group => bool deployed) public deployedByFactory;

    /**
     * @notice Create a complete group with custom mint policy
     * @param _owner Group owner address
     * @param _service Service address (for automation)
     * @param _feeCollection Fee collection address
     * @param _initialConditions Initial membership conditions (can be empty)
     * @param _name Group name
     * @param _symbol Group symbol
     * @param _metadataDigest IPFS metadata digest
     * @param _memberTiers Array of tier levels for initial members (tier 1 = 1 CRC max, etc.)
     * @param _initialMembers Array of initial member addresses
     * @return group The group address
     * @return mintHandler The mint handler address
     * @return treasury The treasury address
     */
    function createCustomGroup(
        address _owner,
        address _service,
        address _feeCollection,
        address[] memory _initialConditions,
        string memory _name,
        string memory _symbol,
        bytes32 _metadataDigest,
        uint256[] memory _memberTiers,
        address[] memory _initialMembers
    ) external returns (
        address group,
        address mintHandler,
        address treasury
    ) {
        // Early revert for long name
        if (bytes(_name).length > 19) revert MaxNameLength19();
        
        // Create Custom Base Group itself
        CustomBaseGroup customBaseGroup = new CustomBaseGroup(
            _owner,
            _service,
            _feeCollection,
            _initialConditions,
            _name,
            _symbol,
            _metadataDigest,
            _memberTiers,
            _initialMembers
        );
        
        group = address(customBaseGroup);
        mintHandler = address(customBaseGroup.BASE_MINT_HANDLER());
        treasury = address(customBaseGroup.BASE_TREASURY());
        
        // Store deployment explicitly for easiest check
        deployedByFactory[group] = true;
        
        emit CustomGroupCreated(group, _owner, mintHandler, treasury);
        
        return (group, mintHandler, treasury);
    }
}
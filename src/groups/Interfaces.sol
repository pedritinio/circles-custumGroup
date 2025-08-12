// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.24;

interface IHub {
    function registerCustomGroup(
        address _mint,
        address _treasury,
        string calldata _name,
        string calldata _symbol,
        bytes32 _metadataDigest
    ) external;
    
    function registerOrganization(string calldata _name, bytes32 _metadataDigest) external;
    function trust(address _trustReceiver, uint96 _expiry) external;
    function isTrusted(address _truster, address _trustee) external view returns (bool);
    function balanceOf(address _account, uint256 _id) external view returns (uint256);
    function burn(uint256 _id, uint256 _amount, bytes calldata _data) external;
    function safeTransferFrom(address _from, address _to, uint256 _id, uint256 _value, bytes memory _data) external;
    function groupMint(address _group, address[] calldata _collateralAvatars, uint256[] calldata _amounts, bytes calldata _data) external;
    function wrap(address _avatar, uint256 _amount, uint8 _circlesType) external returns (address);
}

interface INameRegistry {
    function registerShortName() external;
    function registerShortNameWithNonce(uint256 _nonce) external;
    function updateMetadataDigest(bytes32 _metadataDigest) external;
}

interface ILiftERC20 {
    function ensureERC20(address _avatar, uint8 _circlesType) external returns (address);
}

interface IMembershipCondition {
    function passesMembershipCondition(address _avatar) external returns (bool);
}
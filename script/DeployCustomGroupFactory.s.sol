// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.24;

import "forge-std/Script.sol";
import "../src/groups/CustomGroupFactory.sol";

/**
 * @title Deploy Custom Group Factory Script
 * @notice Script to deploy the CustomGroupFactory and create a complete group
 */
contract DeployCustomGroupFactory is Script {
    function run() external {
        // Get configuration from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("=== Deploying Custom Group Factory ===");
        console.log("Deployer:", deployer);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy the CustomGroupFactory
        CustomGroupFactory factory = new CustomGroupFactory();
        console.log("CustomGroupFactory deployed at:", address(factory));
        
        // Prepare group creation parameters
        address owner = deployer;
        address service = vm.envOr("SERVICE_ADDRESS", deployer);
        address feeCollection = vm.envOr("FEE_COLLECTION_ADDRESS", deployer);
        address[] memory initialConditions = new address[](0);
        string memory groupName = vm.envOr("GROUP_NAME", string("CustomTieredGroup"));
        string memory groupSymbol = vm.envOr("GROUP_SYMBOL", string("CTG"));
        bytes32 metadataDigest = keccak256(abi.encodePacked("ipfs://", groupName));
        
        // Initial members and their tiers
        address[] memory initialMembers = new address[](2);
        uint256[] memory memberTiers = new uint256[](2);
        
        initialMembers[0] = 0x88B811419A2Ad503e53F0B208e24c99767927AAb;
        initialMembers[1] = 0x67BdF78EA1E13D17e39A7f37b816C550359DA1e7;
        memberTiers[0] = 10; // Tier 10 = 10 CRC max
        memberTiers[1] = 5;  // Tier 5 = 5 CRC max
        
        console.log("=== Creating Custom Group ===");
        console.log("Group Name:", groupName);
        console.log("Group Symbol:", groupSymbol);
        console.log("Owner:", owner);
        console.log("Service:", service);
        console.log("Fee Collection:", feeCollection);
        console.log("Initial Members:", initialMembers.length);
        
        // Create the custom group
        (
            address group,
            address mintHandler,
            address treasury
        ) = factory.createCustomGroup(
            owner,
            service,
            feeCollection,
            initialConditions,
            groupName,
            groupSymbol,
            metadataDigest,
            memberTiers,
            initialMembers
        );
        
        vm.stopBroadcast();
        
        console.log("=== Custom Group Created Successfully ===");
        console.log("Group Address:", group);
        console.log("Mint Handler:", mintHandler);
        console.log("Treasury:", treasury);
        
        // Get the mint policy from the group
        address mintPolicy = address(CustomBaseGroup(group).TIERED_MINT_POLICY());
        console.log("Custom Mint Policy:", mintPolicy);
        
        console.log("\n=== Member Tiers Set ===");
        for (uint256 i = 0; i < initialMembers.length; i++) {
            console.log("Member:", initialMembers[i]);
            console.log("Tier:", memberTiers[i], "(max CRC)");
        }
        
        console.log("\n=== Next Steps ===");
        console.log("1. Establish trust relationships between group and members");
        console.log("2. Members should trust the group:", group);
        console.log("3. Test minting through the mint handler:", mintHandler);
        console.log("4. Verify limits are enforced by the custom mint policy");
        
        console.log("\n=== Verification Commands ===");
        console.log("# Check member tiers:");
        console.log("cast call", mintPolicy);
        console.log("'getMemberInfoInCRC(address,address)'", group);
        console.log(initialMembers[0], "--rpc-url $RPC_URL");
        console.log(initialMembers[0], "--rpc-url $RPC_URL");
        console.log("");
        console.log("# Check group mint policy:");
        console.log("cast call 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8");
        console.log("'mintPolicies(address)'", group, "--rpc-url $RPC_URL");
    }
}
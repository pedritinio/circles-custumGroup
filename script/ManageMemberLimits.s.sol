// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.24;

import "forge-std/Script.sol";
import "../src/groups/TieredMintPolicy.sol";

/**
 * @title Manage Member Limits Script
 * @notice Script to manage member limits in TieredMintPolicy
 */
contract ManageMemberLimits is Script {
    function run() external {
        // Get configuration from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address tieredMintPolicyAddress = vm.envAddress("TIERED_MINT_POLICY_ADDRESS");
        address groupAddress = vm.envAddress("GROUP_ADDRESS");
        
        vm.startBroadcast(deployerPrivateKey);

        TieredMintPolicy tieredMintPolicy = TieredMintPolicy(tieredMintPolicyAddress);

        console.log("=== Managing Member Limits ===");
        console.log("TieredMintPolicy:", tieredMintPolicyAddress);
        console.log("Group:", groupAddress);

        // Example: Set individual member limits
        // You can modify these addresses and limits as needed
        
        // Set tier for member 1: tier 5 (5 CRC max)
        address member1 = 0x3333333333333333333333333333333333333333;
        tieredMintPolicy.setMemberTier(groupAddress, member1, 5);
        console.log("Set tier for", member1, ": tier 5 (5 CRC max)");

        // Set tier for member 2: tier 25 (25 CRC max)
        address member2 = 0x4444444444444444444444444444444444444444;
        tieredMintPolicy.setMemberTier(groupAddress, member2, 25);
        console.log("Set tier for", member2, ": tier 25 (25 CRC max)");

        // Example: Set batch tiers
        address[] memory batchMembers = new address[](3);
        uint256[] memory batchTiers = new uint256[](3);
        
        batchMembers[0] = 0x5555555555555555555555555555555555555555;
        batchMembers[1] = 0x6666666666666666666666666666666666666666;
        batchMembers[2] = 0x7777777777777777777777777777777777777777;
        
        batchTiers[0] = 15; // Tier 15 (15 CRC max)
        batchTiers[1] = 30; // Tier 30 (30 CRC max)
        batchTiers[2] = 75; // Tier 75 (75 CRC max)
        
        tieredMintPolicy.setMemberTiersBatch(groupAddress, batchMembers, batchTiers);
        console.log("Set batch tiers for", batchMembers.length, "members");

        vm.stopBroadcast();

        // Verify the limits were set correctly
        console.log("\n=== Verification ===");
        
        // Check individual members
        (uint256 tier1, uint256 totalUsed1, uint256 totalLimit1, uint256 totalRemaining1) = 
            tieredMintPolicy.getMemberInfo(groupAddress, member1);
        console.log("Member 1 tier:", tier1);
        console.log("limit:", totalLimit1 / 1e18);
        console.log("CRC, remaining:", totalRemaining1 / 1e18, "CRC");

        (uint256 tier2, uint256 totalUsed2, uint256 totalLimit2, uint256 totalRemaining2) = 
            tieredMintPolicy.getMemberInfo(groupAddress, member2);
        console.log("Member 2 tier:", tier2);
        console.log("limit:", totalLimit2 / 1e18);
        console.log("CRC, remaining:", totalRemaining2 / 1e18, "CRC");

        // Check batch members
        console.log("Batch members set successfully:", batchMembers.length);
    }

    /**
     * @notice Helper function to check a specific member's info
     */
    function checkMember(address tieredMintPolicyAddress, address groupAddress, address member) external view {
        TieredMintPolicy tieredMintPolicy = TieredMintPolicy(tieredMintPolicyAddress);
        
        (uint256 tier, uint256 totalUsed, uint256 totalLimit, uint256 totalRemaining) = 
            tieredMintPolicy.getMemberInfo(groupAddress, member);
            
        console.log("=== Member Info ===");
        console.log("Member:", member);
        console.log("Tier:", tier);
        console.log("Total Limit:", totalLimit / 1e18);
        console.log("Total Used:", totalUsed / 1e18);
        console.log("Remaining:", totalRemaining / 1e18);
    }
}
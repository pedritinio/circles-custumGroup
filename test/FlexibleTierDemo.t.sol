// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.13;

import {Test} from "forge-std/Test.sol";
import "forge-std/console.sol";
import "../src/groups/TieredMintPolicy.sol";

/**
 * @title Flexible Tier Demo Test
 * @notice Demonstrates that any positive number can be used as a tier
 */
contract FlexibleTierDemo is Test {
    TieredMintPolicy public tieredMintPolicy;
    
    address public groupOwner = address(0x1);
    address public group = address(0x2);
    address public member1 = address(0x3);
    address public member2 = address(0x4);
    address public member3 = address(0x5);
    address public member4 = address(0x6);

    function setUp() public {
        tieredMintPolicy = new TieredMintPolicy();
        
        // Initialize group
        vm.prank(groupOwner);
        tieredMintPolicy.initializeGroup(group);
    }

    function testFlexibleTierNumbers() public {
        console.log("=== Demonstrating Flexible Tier System ===");
        
        // Set various tier numbers - any positive integer works!
        vm.startPrank(groupOwner);
        
        tieredMintPolicy.setMemberTier(group, member1, 1);      // Tier 1
        tieredMintPolicy.setMemberTier(group, member2, 87);     // Tier 87
        tieredMintPolicy.setMemberTier(group, member3, 989);    // Tier 989
        tieredMintPolicy.setMemberTier(group, member4, 12345);  // Tier 12345
        
        vm.stopPrank();
        
        // Verify all tiers work correctly
        (uint256 tier1, uint256 used1, uint256 limit1, uint256 remaining1) = 
            tieredMintPolicy.getMemberInfo(group, member1);
        assertEq(tier1, 1);
        assertEq(limit1, 1 * 1e18);
        assertEq(remaining1, 1 * 1e18);
        console.log("Member 1: Tier", tier1);
        
        (uint256 tier2, uint256 used2, uint256 limit2, uint256 remaining2) = 
            tieredMintPolicy.getMemberInfo(group, member2);
        assertEq(tier2, 87);
        assertEq(limit2, 87 * 1e18);
        assertEq(remaining2, 87 * 1e18);
        console.log("Member 2: Tier", tier2);
        
        (uint256 tier3, uint256 used3, uint256 limit3, uint256 remaining3) = 
            tieredMintPolicy.getMemberInfo(group, member3);
        assertEq(tier3, 989);
        assertEq(limit3, 989 * 1e18);
        assertEq(remaining3, 989 * 1e18);
        console.log("Member 3: Tier", tier3);
        
        (uint256 tier4, uint256 used4, uint256 limit4, uint256 remaining4) = 
            tieredMintPolicy.getMemberInfo(group, member4);
        assertEq(tier4, 12345);
        assertEq(limit4, 12345 * 1e18);
        assertEq(remaining4, 12345 * 1e18);
        console.log("Member 4: Tier", tier4);
    }

    function testBatchFlexibleTiers() public {
        console.log("=== Batch Setting Flexible Tiers ===");
        
        address[] memory members = new address[](6);
        uint256[] memory tiers = new uint256[](6);
        
        members[0] = member1;
        members[1] = member2;
        members[2] = member3;
        members[3] = member4;
        members[4] = address(0x7);
        members[5] = address(0x8);
        
        // Any random numbers work as tiers!
        tiers[0] = 42;      // Tier 42
        tiers[1] = 777;     // Tier 777
        tiers[2] = 1337;    // Tier 1337
        tiers[3] = 9999;    // Tier 9999
        tiers[4] = 50000;   // Tier 50000
        tiers[5] = 999999;  // Tier 999999
        
        vm.prank(groupOwner);
        tieredMintPolicy.setMemberTiersBatch(group, members, tiers);
        
        // Verify all tiers were set correctly
        for (uint256 i = 0; i < members.length; i++) {
            (uint256 tier,,,) = tieredMintPolicy.getMemberInfo(group, members[i]);
            assertEq(tier, tiers[i]);
            console.log("Member", i, "Tier", tier);
        }
    }

    function testMintingWithFlexibleTiers() public {
        console.log("=== Testing Minting with Flexible Tiers ===");
        
        // Set tier 87 for member1
        vm.prank(groupOwner);
        tieredMintPolicy.setMemberTier(group, member1, 87);
        
        uint256[] memory collateral = new uint256[](1);
        uint256[] memory amounts = new uint256[](1);
        
        // Test minting 50 CRC (within 87 limit)
        amounts[0] = 50 * 1e18;
        bool result = tieredMintPolicy.beforeMintPolicy(member1, group, collateral, amounts, "");
        assertTrue(result);
        console.log("SUCCESS: Minting 50 CRC with Tier 87");
        
        // Test minting another 37 CRC (total would be 87, exactly at limit)
        amounts[0] = 37 * 1e18;
        result = tieredMintPolicy.beforeMintPolicy(member1, group, collateral, amounts, "");
        assertTrue(result);
        console.log("SUCCESS: Minting 37 CRC more (total 87)");
        
        // Test minting 1 more CRC (would exceed 87 limit)
        amounts[0] = 1 * 1e18;
        result = tieredMintPolicy.beforeMintPolicy(member1, group, collateral, amounts, "");
        assertFalse(result);
        console.log("REJECTED: Minting 1 more CRC (would exceed 87)");
        
        // Verify final state
        (uint256 tier, uint256 used, uint256 limit, uint256 remaining) = 
            tieredMintPolicy.getMemberInfo(group, member1);
        assertEq(tier, 87);
        assertEq(used, 87 * 1e18);
        assertEq(limit, 87 * 1e18);
        assertEq(remaining, 0);
        console.log("Final state: Used", used / 1e18);
        console.log("CRC out of", limit / 1e18, "CRC limit");
    }

    function testExtremelyLargeTiers() public {
        console.log("=== Testing Extremely Large Tiers ===");
        
        // Test very large tier numbers
        uint256 largeTier = 1000000; // 1 million CRC
        
        vm.prank(groupOwner);
        tieredMintPolicy.setMemberTier(group, member1, largeTier);
        
        (uint256 tier, uint256 used, uint256 limit, uint256 remaining) = 
            tieredMintPolicy.getMemberInfo(group, member1);
        
        assertEq(tier, largeTier);
        assertEq(limit, largeTier * 1e18);
        assertEq(remaining, largeTier * 1e18);
        
        console.log("SUCCESS: Tier", largeTier, "works perfectly!");
        console.log("Limit:", limit / 1e18, "CRC");
    }
}
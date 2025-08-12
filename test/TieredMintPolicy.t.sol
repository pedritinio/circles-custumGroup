// SPDX-License-Identifier: AGPL-3.0-only
pragma solidity >=0.8.13;

import {Test} from "forge-std/Test.sol";
import {StdCheats} from "forge-std/StdCheats.sol";
import "forge-std/console.sol";
import "../src/groups/TieredMintPolicy.sol";
import "./groups/groupSetup.sol";

contract TieredMintPolicyTest is Test, GroupSetup {
    TieredMintPolicy public tieredMintPolicy;
    
    address public groupOwner;
    address public group;
    address public member1;
    address public member2;

    // Constructor
    constructor() GroupSetup() {}

    function setUp() public {
        groupSetup();
        
        tieredMintPolicy = new TieredMintPolicy();
        
        // Use addresses from the setup
        groupOwner = addresses[0];
        group = addresses[35];
        member1 = addresses[1];
        member2 = addresses[2];
        
        // Initialize group
        vm.prank(groupOwner);
        tieredMintPolicy.initializeGroup(group);
    }

    function testInitializeGroup() public {
        address newGroup = address(0x5);
        
        vm.prank(groupOwner);
        tieredMintPolicy.initializeGroup(newGroup);
        
        assertEq(tieredMintPolicy.groupOwners(newGroup), groupOwner);
    }

    function testSetMemberTier() public {
        vm.prank(groupOwner);
        tieredMintPolicy.setMemberTier(group, member1, 10); // Tier 10 (10 CRC max)
        
        (uint256 tier, uint256 totalUsed, uint256 totalLimit, uint256 totalRemaining) = tieredMintPolicy.getMemberInfo(group, member1);
        assertEq(tier, 10);
        assertEq(totalLimit, 10 * 1e18); // Should be 10 CRC in wei
        assertEq(totalUsed, 0);
        assertEq(totalRemaining, 10 * 1e18);
    }

    function testSetMemberTiersBatch() public {
        address[] memory members = new address[](2);
        uint256[] memory tiers = new uint256[](2);
        
        members[0] = member1;
        members[1] = member2;
        tiers[0] = 5;  // Tier 5 (5 CRC max)
        tiers[1] = 15; // Tier 15 (15 CRC max)
        
        vm.prank(groupOwner);
        tieredMintPolicy.setMemberTiersBatch(group, members, tiers);
        
        (uint256 tier1, uint256 totalUsed1, uint256 totalLimit1,) = tieredMintPolicy.getMemberInfo(group, member1);
        (uint256 tier2, uint256 totalUsed2, uint256 totalLimit2,) = tieredMintPolicy.getMemberInfo(group, member2);
        
        assertEq(tier1, 5);
        assertEq(tier2, 15);
        assertEq(totalLimit1, 5 * 1e18);
        assertEq(totalLimit2, 15 * 1e18);
        assertEq(totalUsed1, 0);
        assertEq(totalUsed2, 0);
    }

    function testBeforeMintPolicy() public {
        // Set member tier to 10 (10 CRC max)
        vm.prank(groupOwner);
        tieredMintPolicy.setMemberTier(group, member1, 10);
        
        // Test successful mint within limits (5 CRC)
        uint256[] memory collateral = new uint256[](1);
        uint256[] memory amounts = new uint256[](1);
        amounts[0] = 5 * 1e18; // 5 CRC
        
        bool result = tieredMintPolicy.beforeMintPolicy(
            member1,
            group,
            collateral,
            amounts,
            ""
        );
        
        assertTrue(result);
        
        // Check updated usage
        (uint256 tier, uint256 totalUsed, uint256 totalLimit, uint256 totalRemaining) = tieredMintPolicy.getMemberInfo(group, member1);
        assertEq(tier, 10);
        assertEq(totalUsed, 5 * 1e18);
        assertEq(totalLimit, 10 * 1e18);
        assertEq(totalRemaining, 5 * 1e18);
    }

    function testBeforeMintPolicyExceedsLimit() public {
        // Set member tier to 10 (10 CRC max)
        vm.prank(groupOwner);
        tieredMintPolicy.setMemberTier(group, member1, 10);
        
        // Try to mint more than total limit (15 CRC)
        uint256[] memory collateral = new uint256[](1);
        uint256[] memory amounts = new uint256[](1);
        amounts[0] = 15 * 1e18; // 15 CRC
        
        bool result = tieredMintPolicy.beforeMintPolicy(
            member1,
            group,
            collateral,
            amounts,
            ""
        );
        
        assertFalse(result);
    }

    function testBeforeMintPolicyNoTier() public {
        // Member has no tier set (default is 0)
        uint256[] memory collateral = new uint256[](1);
        uint256[] memory amounts = new uint256[](1);
        amounts[0] = 1 * 1e18; // 1 CRC
        
        bool result = tieredMintPolicy.beforeMintPolicy(
            member1,
            group,
            collateral,
            amounts,
            ""
        );
        
        assertFalse(result);
    }

    function testProgressiveMinting() public {
        // Set member tier to 10 (10 CRC max)
        vm.prank(groupOwner);
        tieredMintPolicy.setMemberTier(group, member1, 10);
        
        uint256[] memory collateral = new uint256[](1);
        uint256[] memory amounts = new uint256[](1);
        
        // First mint: 3 CRC
        amounts[0] = 3 * 1e18;
        assertTrue(tieredMintPolicy.beforeMintPolicy(member1, group, collateral, amounts, ""));
        
        // Check usage
        (uint256 tier, uint256 totalUsed,, uint256 totalRemaining) = tieredMintPolicy.getMemberInfo(group, member1);
        assertEq(tier, 10);
        assertEq(totalUsed, 3 * 1e18);
        assertEq(totalRemaining, 7 * 1e18);
        
        // Second mint: 4 CRC (total 7 CRC)
        amounts[0] = 4 * 1e18;
        assertTrue(tieredMintPolicy.beforeMintPolicy(member1, group, collateral, amounts, ""));
        
        // Check usage
        (tier, totalUsed,, totalRemaining) = tieredMintPolicy.getMemberInfo(group, member1);
        assertEq(totalUsed, 7 * 1e18);
        assertEq(totalRemaining, 3 * 1e18);
        
        // Third mint: 4 CRC (would exceed limit)
        amounts[0] = 4 * 1e18;
        assertFalse(tieredMintPolicy.beforeMintPolicy(member1, group, collateral, amounts, ""));
        
        // But 3 CRC should work
        amounts[0] = 3 * 1e18;
        assertTrue(tieredMintPolicy.beforeMintPolicy(member1, group, collateral, amounts, ""));
        
        // Now at limit
        (tier, totalUsed,, totalRemaining) = tieredMintPolicy.getMemberInfo(group, member1);
        assertEq(totalUsed, 10 * 1e18);
        assertEq(totalRemaining, 0);
    }

    function testGetMemberInfoInCRC() public {
        // Set member tier to 25 (25 CRC max)
        vm.prank(groupOwner);
        tieredMintPolicy.setMemberTier(group, member1, 25);
        
        // Mint 10 CRC
        uint256[] memory collateral = new uint256[](1);
        uint256[] memory amounts = new uint256[](1);
        amounts[0] = 10 * 1e18;
        tieredMintPolicy.beforeMintPolicy(member1, group, collateral, amounts, "");
        
        // Check info in CRC units
        (uint256 tier, uint256 totalUsedCRC, uint256 totalLimitCRC, uint256 totalRemainingCRC) = 
            tieredMintPolicy.getMemberInfoInCRC(group, member1);
            
        assertEq(tier, 25);
        assertEq(totalUsedCRC, 10);
        assertEq(totalLimitCRC, 25);
        assertEq(totalRemainingCRC, 15);
    }

    function testOnlyGroupOwnerModifier() public {
        // Try to set tier as non-owner
        vm.prank(member1);
        vm.expectRevert("TieredMintPolicy: Not group owner");
        tieredMintPolicy.setMemberTier(group, member2, 5);
    }
}
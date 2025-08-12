# 🎯 Complete Guide: Custom Mint Policy with Flexible Tier System

## 📋 Overview

This guide provides everything you need to deploy and manage custom Circles groups with flexible tier-based mint policies. The tier system is completely flexible - any positive number can be used as a tier, where the tier number directly equals the maximum CRC a member can mint (lifetime total).

### ✨ Key Features
- **Complete Flexibility**: Any positive number as tier (1, 87, 1337, 50000, etc.)
- **Lifetime Limits**: Simple total tracking, no daily resets
- **Dynamic Management**: Change member tiers anytime
- **Batch Operations**: Set multiple member tiers at once
- **Full Integration**: Works with Circles Hub infrastructure

---

## 🏗️ Architecture

### Core Contracts
| Contract | Purpose |
|----------|---------|
| **CustomGroupFactory** | Factory to deploy complete groups with custom mint policies |
| **TieredMintPolicy** | Flexible tier-based mint policy (tier number = max CRC) |
| **CustomBaseGroup** | Group contract with tier management functions |
| **CustomBaseTreasury** | Treasury for holding collateral |
| **CustomBaseMintHandler** | Handles minting and ERC1155/ERC20 conversion |

### Contract Relationships
```
CustomGroupFactory
├── Deploys CustomBaseGroup (main group contract)
│   ├── Deploys TieredMintPolicy (mint policy)
│   ├── Deploys CustomBaseTreasury (treasury)
│   └── Deploys CustomBaseMintHandler (mint handler)
└── Registers group with Circles Hub
```

---

## 🚀 Deployment Guide

### Prerequisites
1. **Environment Setup**
```bash
# Required environment variables in .env
PRIVATE_KEY="0x..." # Group owner private key
RPC_URL="https://rpc.gnosischain.com"

# Optional customization
GROUP_NAME="MyCustomGroup"
GROUP_SYMBOL="MCG"
SERVICE_ADDRESS="0x..." # Optional, defaults to deployer
FEE_COLLECTION_ADDRESS="0x..." # Optional, defaults to deployer
```

2. **Initial Members Configuration**
Edit `script/DeployCustomGroupFactory.s.sol` to set initial members and their tiers:
```solidity
// Initial members and their tiers
address[] memory initialMembers = new address[](3);
uint256[] memory memberTiers = new uint256[](3);

initialMembers[0] = 0x1234567890123456789012345678901234567890;
initialMembers[1] = 0x2345678901234567890123456789012345678901;
initialMembers[2] = 0x3456789012345678901234567890123456789012;

memberTiers[0] = 10;   // Tier 10 = 10 CRC max
memberTiers[1] = 87;   // Tier 87 = 87 CRC max
memberTiers[2] = 1337; // Tier 1337 = 1,337 CRC max
```

### Deployment Steps

#### 1. Deploy the Complete System
```bash
forge script script/DeployCustomGroupFactory.s.sol \
  --broadcast \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY
```

#### 2. Save Contract Addresses
The deployment will output all contract addresses. Save these for future reference:
- **CustomGroupFactory**: Factory contract address
- **Custom Group**: Main group contract address
- **TieredMintPolicy**: Mint policy contract address
- **CustomBaseMintHandler**: Mint handler address
- **CustomBaseTreasury**: Treasury address

#### 3. Verify Deployment
```bash
# Check member tiers were set correctly
cast call <TIERED_MINT_POLICY_ADDRESS> \
  "getMemberInfoInCRC(address,address)" \
  <GROUP_ADDRESS> \
  <MEMBER_ADDRESS> \
  --rpc-url $RPC_URL

# Verify group is registered with custom mint policy
cast call 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 \
  "mintPolicies(address)" \
  <GROUP_ADDRESS> \
  --rpc-url $RPC_URL
```

---

## 🤝 Trust Relationship Setup

### Step 1: Members Trust the Group
Each member must trust the group to enable minting:

```bash
# Member trusts the group (run with member's private key)
cast send 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 \
  "trust(address,uint96)" \
  <GROUP_ADDRESS> \
  18446744073709551615 \
  --private-key <MEMBER_PRIVATE_KEY> \
  --rpc-url $RPC_URL
```

### Step 2: Group Trusts Members
Group owner establishes trust to members:

```bash
# Group trusts member (run with group owner's private key)
cast send <GROUP_ADDRESS> \
  "trust(address,uint96)" \
  <MEMBER_ADDRESS> \
  18446744073709551615 \
  --private-key $PRIVATE_KEY \
  --rpc-url $RPC_URL
```

### Verification
```bash
# Check if member trusts group
cast call 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 \
  "isTrusted(address,address)" \
  <MEMBER_ADDRESS> \
  <GROUP_ADDRESS> \
  --rpc-url $RPC_URL

# Check if group trusts member
cast call 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 \
  "isTrusted(address,address)" \
  <GROUP_ADDRESS> \
  <MEMBER_ADDRESS> \
  --rpc-url $RPC_URL
```

---

## ⚙️ Tier Management

### Set Individual Member Tier
```bash
# Set member to any tier (e.g., tier 42 = 42 CRC max)
cast send <GROUP_ADDRESS> \
  "setMemberTier(address,uint256)" \
  <MEMBER_ADDRESS> \
  42 \
  --private-key $PRIVATE_KEY \
  --rpc-url $RPC_URL
```

### Set Multiple Member Tiers (Batch)
```bash
# Set multiple members with different tiers
cast send <GROUP_ADDRESS> \
  "setMemberTiersBatch(address[],uint256[])" \
  "[0x1111111111111111111111111111111111111111,0x2222222222222222222222222222222222222222]" \
  "[777,9999]" \
  --private-key $PRIVATE_KEY \
  --rpc-url $RPC_URL
```

### Update Existing Member Tier
```bash
# Increase member's tier limit (e.g., from 5 to 10)
cast send <GROUP_ADDRESS> \
  "setMemberTier(address,uint256)" \
  <MEMBER_ADDRESS> \
  10 \
  --private-key $PRIVATE_KEY \
  --rpc-url $RPC_URL
```

### Check Member Information
```bash
# Get detailed member info
cast call <TIERED_MINT_POLICY_ADDRESS> \
  "getMemberInfoInCRC(address,address)" \
  <GROUP_ADDRESS> \
  <MEMBER_ADDRESS> \
  --rpc-url $RPC_URL

# Returns: [tier, totalUsed, totalLimit, totalRemaining]
# Example output: [10, 3, 10, 7] = Tier 10, used 3 CRC, limit 10 CRC, 7 remaining
```

---

## 💰 Member Minting Guide

### Prerequisites for Minting
1. ✅ Member has personal CRC balance (as collateral)
2. ✅ Mutual trust established (member ↔ group)
3. ✅ Member has tier assigned (tier > 0)
4. ✅ Member has remaining tier limit

### Minting Process
Members use the `groupMint` function to mint group CRC:

```bash
# Member mints 1 CRC (uses personal CRC as collateral)
cast send 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 \
  "groupMint(address,address[],uint256[],bytes)" \
  <GROUP_ADDRESS> \
  "[<MEMBER_ADDRESS>]" \
  "[1000000000000000000]" \
  "0x" \
  --private-key <MEMBER_PRIVATE_KEY> \
  --rpc-url $RPC_URL
```

### Minting Parameters Explained
- **Group Address**: The custom group address
- **Collateral Avatars**: Array with member's address (using own CRC as collateral)
- **Amounts**: Array with amount in wei (1000000000000000000 = 1 CRC)
- **Data**: Empty bytes "0x" for basic minting

### Check Minting Results
```bash
# Check member's group CRC balance
cast call 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 \
  "balanceOf(address,uint256)" \
  <MEMBER_ADDRESS> \
  <GROUP_ADDRESS> \
  --rpc-url $RPC_URL

# Check updated tier usage
cast call <TIERED_MINT_POLICY_ADDRESS> \
  "getMemberInfoInCRC(address,address)" \
  <GROUP_ADDRESS> \
  <MEMBER_ADDRESS> \
  --rpc-url $RPC_URL
```

---

## 🛠️ Management Scripts

### Available Scripts

#### 1. Deploy Complete System
**File**: `script/DeployCustomGroupFactory.s.sol`
**Purpose**: Deploy factory and create complete group with initial members
**Usage**:
```bash
forge script script/DeployCustomGroupFactory.s.sol --broadcast --rpc-url $RPC_URL --private-key $PRIVATE_KEY
```

#### 2. Manage Member Limits
**File**: `script/ManageMemberLimits.s.sol`
**Purpose**: Add/update member tiers after deployment
**Configuration**: Edit the script to set desired members and tiers
**Usage**:
```bash
# Set environment variables first
export TIERED_MINT_POLICY_ADDRESS="<your_mint_policy_address>"
export GROUP_ADDRESS="<your_group_address>"

forge script script/ManageMemberLimits.s.sol --broadcast --rpc-url $RPC_URL --private-key $PRIVATE_KEY
```

---

## 🧪 Testing & Verification

### Test Tier Flexibility
```bash
# Test unusual tier numbers
cast send <GROUP_ADDRESS> "setMemberTier(address,uint256)" <MEMBER> 1337 --private-key $PRIVATE_KEY --rpc-url $RPC_URL
cast send <GROUP_ADDRESS> "setMemberTier(address,uint256)" <MEMBER> 50000 --private-key $PRIVATE_KEY --rpc-url $RPC_URL
cast send <GROUP_ADDRESS> "setMemberTier(address,uint256)" <MEMBER> 999999 --private-key $PRIVATE_KEY --rpc-url $RPC_URL
```

### Test Limit Enforcement
```bash
# Try to mint more than tier limit (should fail)
cast send 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 \
  "groupMint(address,address[],uint256[],bytes)" \
  <GROUP_ADDRESS> \
  "[<MEMBER_ADDRESS>]" \
  "[999000000000000000000]" \
  "0x" \
  --private-key <MEMBER_PRIVATE_KEY> \
  --rpc-url $RPC_URL
```

### Run Comprehensive Tests
```bash
# Run all contract tests
forge test --match-contract TieredMintPolicyTest -v

# Run flexibility demo tests
forge test --match-contract FlexibleTierDemo -v
```

---

## 🔧 Troubleshooting

### Common Issues

#### 1. "OnlyOwner" Error
**Problem**: Trying to manage tiers with wrong account
**Solution**: Use the group owner's private key (deployer account)

#### 2. "Not group owner" Error in Mint Policy
**Problem**: Calling mint policy functions directly
**Solution**: Use group contract functions instead:
- ❌ `tieredMintPolicy.setMemberTier(...)`
- ✅ `customGroup.setMemberTier(...)`

#### 3. "No path found" Error in UI
**Problem**: UI can't find transfer path
**Solution**: Use `groupMint` function instead of direct transfers

#### 4. Minting Fails with Policy Error
**Problem**: Member exceeds tier limit or has no tier
**Solutions**:
- Check member's remaining limit
- Increase tier limit if needed
- Ensure member has tier > 0

### Verification Commands
```bash
# Check group owner
cast call <GROUP_ADDRESS> "owner()" --rpc-url $RPC_URL

# Check mint policy owner for group
cast call <TIERED_MINT_POLICY_ADDRESS> "groupOwners(address)" <GROUP_ADDRESS> --rpc-url $RPC_URL

# Check member's personal CRC balance
cast call 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 "balanceOf(address,uint256)" <MEMBER_ADDRESS> <MEMBER_ADDRESS> --rpc-url $RPC_URL
```

---

## 📊 Example Deployment

### Real Deployment on Gnosis Chain
Here's a working example from our testing:

```
CustomGroupFactory: 0xfaeB82D3eb94ffD59f53c80cf13B5aAADcE30ef6
Custom Group: 0xf1DCa3600444517470051D51dfcf67298575E741
TieredMintPolicy: 0x7aA33D219E6A7CC32F2ed5de489092B72336B4c3
Mint Handler: 0xE7ba5CcF038f159CBF7a7f96777ec7120a79bf1D
Treasury: 0xB587e65634B446f38533CCD389d80A7cCC13f7b5

Initial Members:
- 0x88B811419A2Ad503e53F0B208e24c99767927AAb: Tier 10 (10 CRC max)
- 0x67BdF78EA1E13D17e39A7f37b816C550359DA1e7: Tier 7 (7 CRC max)

Additional Members Added:
- 0x1234567890123456789012345678901234567890: Tier 87 (87 CRC max)
- 0x9999999999999999999999999999999999999999: Tier 1337 (1,337 CRC max)
```

### Successful Test Results
- ✅ Member minted 7 CRC within tier 7 limit
- ✅ Tier limit increased from 5 to 7 dynamically
- ✅ Minting rejected when attempting to exceed limits
- ✅ Batch tier setting with unusual numbers (42, 777, 9999)
- ✅ All tier numbers work (1, 87, 1337, 50000, etc.)

---

## 🎯 Best Practices

### Security
- Always verify contract addresses before transactions
- Use hardware wallets for group owner keys
- Test on testnet before mainnet deployment
- Keep private keys secure and never share them

### Tier Management
- Start with conservative tier limits
- Monitor member usage patterns
- Use batch operations for efficiency
- Document tier assignments for your team

### Operations
- Establish trust relationships immediately after deployment
- Test minting with small amounts first
- Keep track of all contract addresses
- Regular verification of member limits and usage

---

## 📚 Additional Resources

### Contract Interfaces
- **Circles Hub**: `0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8`
- **LiftERC20**: `0x5F99a795dD2743C36D63511f0D4bc667e6d3cDB5`
- **Name Registry**: `0xA27566fD89162cC3D40Cb59c87AAaA49B85F3474`

### Useful Links
- **Gnosis Chain Explorer**: https://gnosisscan.io/
- **Circles Documentation**: https://docs.aboutcircles.com/
- **Foundry Documentation**: https://book.getfoundry.sh/

---

**🎉 Your custom mint policy system is ready for production use!**

The tier system provides complete flexibility while maintaining security and proper limit enforcement. Any positive number can be used as a tier, making it adaptable to any use case.
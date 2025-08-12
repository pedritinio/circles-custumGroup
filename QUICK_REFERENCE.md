# 🚀 Quick Reference - Custom Mint Policy

## 📋 Essential Commands

### Deploy System
```bash
forge script script/DeployCustomGroupFactory.s.sol --broadcast --rpc-url $RPC_URL --private-key $PRIVATE_KEY
```

### Trust Setup
```bash
# Member trusts group
cast send 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 "trust(address,uint96)" <GROUP> 18446744073709551615 --private-key <MEMBER_KEY> --rpc-url $RPC_URL

# Group trusts member
cast send <GROUP> "trust(address,uint96)" <MEMBER> 18446744073709551615 --private-key $PRIVATE_KEY --rpc-url $RPC_URL
```

### Tier Management
```bash
# Set individual tier
cast send <GROUP> "setMemberTier(address,uint256)" <MEMBER> <TIER_NUMBER> --private-key $PRIVATE_KEY --rpc-url $RPC_URL

# Set batch tiers
cast send <GROUP> "setMemberTiersBatch(address[],uint256[])" "[<MEMBER1>,<MEMBER2>]" "[<TIER1>,<TIER2>]" --private-key $PRIVATE_KEY --rpc-url $RPC_URL
```

### Member Minting
```bash
# Mint group CRC
cast send 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 "groupMint(address,address[],uint256[],bytes)" <GROUP> "[<MEMBER>]" "[1000000000000000000]" "0x" --private-key <MEMBER_KEY> --rpc-url $RPC_URL
```

### Check Status
```bash
# Check member info
cast call <MINT_POLICY> "getMemberInfoInCRC(address,address)" <GROUP> <MEMBER> --rpc-url $RPC_URL

# Check group CRC balance
cast call 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 "balanceOf(address,uint256)" <MEMBER> <GROUP> --rpc-url $RPC_URL
```

## 🎯 Key Concepts

- **Tier Number = Max CRC**: Tier 10 = 10 CRC max, Tier 1337 = 1,337 CRC max
- **Any Positive Number**: 1, 87, 999, 50000 - all valid tiers
- **Lifetime Limits**: No daily resets, simple total tracking
- **Dynamic Updates**: Change tiers anytime as group owner

## 📍 Contract Addresses (Example)
```
Group: 0xf1DCa3600444517470051D51dfcf67298575E741
Mint Policy: 0x7aA33D219E6A7CC32F2ed5de489092B72336B4c3
Mint Handler: 0xE7ba5CcF038f159CBF7a7f96777ec7120a79bf1D
Treasury: 0xB587e65634B446f38533CCD389d80A7cCC13f7b5
```

## ⚡ Environment Variables
```bash
PRIVATE_KEY="0x..." # Group owner key
RPC_URL="https://rpc.gnosischain.com"
GROUP_NAME="MyCustomGroup"
GROUP_SYMBOL="MCG"
```
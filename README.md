# Circles Custom Group with Flexible Tier System 🎯

A complete implementation of custom Circles groups with flexible tier-based mint policies. Built on top of Circles Protocol v2, this system allows group owners to set individual CRC limits for members using any positive number as a tier.

## 🚀 **Live Deployment on Gnosis Chain**

| Contract | Address | Status |
|----------|---------|--------|
| **Custom Group** | [`0xf1DCa3600444517470051D51dfcf67298575E741`](https://gnosisscan.io/address/0xf1DCa3600444517470051D51dfcf67298575E741) | ✅ **LIVE & TESTED** |
| **TieredMintPolicy** | [`0x7aA33D219E6A7CC32F2ed5de489092B72336B4c3`](https://gnosisscan.io/address/0x7aA33D219E6A7CC32F2ed5de489092B72336B4c3) | ✅ **LIVE & TESTED** |
| **CustomGroupFactory** | [`0xfaeB82D3eb94ffD59f53c80cf13B5aAADcE30ef6`](https://gnosisscan.io/address/0xfaeB82D3eb94ffD59f53c80cf13B5aAADcE30ef6) | ✅ **LIVE & TESTED** |

## ✨ **Key Features**

### 🎯 **Complete Flexibility**
- **Any positive number as tier**: 1, 87, 1337, 50000, 999999 - whatever you want!
- **No predefined categories**: Direct number = max CRC mintable
- **Dynamic updates**: Change member tiers anytime

### 📊 **Simple & Effective**
- **Lifetime limits**: No daily resets, just total tracking
- **Real-time monitoring**: Check usage and remaining limits instantly
- **Batch operations**: Set multiple member tiers at once

### 🔧 **Full Integration**
- **Works with Circles Hub**: Proper registration and trust relationships
- **ERC1155/ERC20 support**: Complete mint handler with token conversion
- **Treasury system**: Collateral management and burning

## 🧪 **Proven Testing Results**

### ✅ **Successfully Tested Scenarios**
- ✅ **Tier 5 Member**: Minted 5 CRC, reached limit, further mints rejected
- ✅ **Flexible Tiers**: Added members with tiers 87, 1337, 42, 777, 9999
- ✅ **Batch Operations**: Set multiple member tiers simultaneously
- ✅ **Limit Enforcement**: System correctly rejects mints exceeding tier limits
- ✅ **Real-time Tracking**: Usage updated immediately after each mint

### 📋 **Test Results Summary**
```
Member: 0x67BdF78EA1E13D17e39A7f37b816C550359DA1e7
├── Tier: 5 (5 CRC maximum)
├── Total Used: 5 CRC ✅ (LIMIT REACHED)
├── Remaining: 0 CRC
└── Status: All mints working, limits enforced perfectly
```

## 📚 **Documentation**

- **[📖 Complete Guide](CUSTOM_MINT_POLICY_COMPLETE_GUIDE.md)** - Full deployment and management guide
- **[🚀 Simple Tier System](SIMPLE_TIER_SYSTEM.md)** - How the flexible tier system works
- **[🧪 Test Results](NEW_DEPLOYMENT_TEST_RESULTS.md)** - Comprehensive testing documentation
- **[📋 Deployment Summary](DEPLOYMENT_SUMMARY.md)** - Live deployment details

## 🚀 **Quick Start**

### 1. **Deploy Your Own Custom Group**
```bash
# Clone the repository
git clone https://github.com/pedritinio/circles-custumGroup
cd circles-custumGroup

# Install dependencies
forge install

# Configure your deployment
cp .env.example .env
# Edit .env with your private key and settings

# Deploy to Gnosis Chain
forge script script/DeployCustomGroupFactory.s.sol --broadcast --rpc-url $RPC_URL --private-key $PRIVATE_KEY
```

### 2. **Manage Member Tiers**
```bash
# Set individual member tier (any positive number)
cast send <GROUP_ADDRESS> "setMemberTier(address,uint256)" <MEMBER_ADDRESS> 87 --private-key $PRIVATE_KEY --rpc-url $RPC_URL

# Set batch member tiers
cast send <GROUP_ADDRESS> "setMemberTiersBatch(address[],uint256[])" "[<MEMBER1>,<MEMBER2>]" "[42,1337]" --private-key $PRIVATE_KEY --rpc-url $RPC_URL
```

### 3. **Test Minting**
```bash
# Member mints group CRC (using personal CRC as collateral)
cast send 0xc12C1E50ABB450d6205Ea2C3Fa861b3B834d13e8 "groupMint(address,address[],uint256[],bytes)" <GROUP_ADDRESS> "[<MEMBER_ADDRESS>]" "[1000000000000000000]" "0x" --private-key <MEMBER_PRIVATE_KEY> --rpc-url $RPC_URL
```

## 🎯 **How It Works**

### **Flexible Tier System**
- **Tier 1** = Member can mint maximum 1 CRC (lifetime)
- **Tier 87** = Member can mint maximum 87 CRC (lifetime)
- **Tier 1337** = Member can mint maximum 1,337 CRC (lifetime)
- **Any positive number works!** No predefined categories.

### **Simple Process**
1. **Deploy**: Create custom group with initial member tiers
2. **Trust**: Establish trust relationships (group ↔ members)
3. **Mint**: Members use `groupMint` to mint within their tier limits
4. **Manage**: Group owner can update member tiers anytime

### **Architecture**
- **TieredMintPolicy**: Enforces flexible tier-based limits
- **CustomGroupFactory**: Creates complete groups with custom policies
- **CustomBaseGroup**: Group contract with tier management functions
- **CustomBaseTreasury**: Holds collateral from minting
- **CustomBaseMintHandler**: Handles minting and ERC20 conversion

## Documentation

For more details on Circles and details of the implementation please refer to [https://aboutcircles.github.io/circles-contracts-v2/](https://aboutcircles.github.io/circles-contracts-v2/)

## Getting Started

🐲 **Beta Status**: This repository is in beta and actively developed in the open. Initial reviews have been completed, we welcome community engagement for wider testing and integration. As AGPL-licensed software, it's provided as-is. We encourage thorough review and testing before any production use.


### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)

### Installation

1. Clone the repository:
    ```bash
    git clone https://github.com/pedritinio/circles-custumGroup
    cd circles-custumGroup
    ```
2. Install dependencies:
    ```bash
    forge install
    ```

### Building

1. Compile the contracts:
    ```bash
    forge build
    ```

### Testing

1. Run the custom tier system tests:
    ```bash
    forge test --match-contract TieredMintPolicyTest -v
    ```
2. Run the flexibility demo:
    ```bash
    forge test --match-contract FlexibleTierDemo -v
    ```
3. For a gas report:
    ```bash
    forge test --gas-report
    ```

### Deployment

#### Deploy Custom Group to Gnosis Chain:

1. Copy `.env.example` to `.env` and configure:
    ```bash
    # Required
    PRIVATE_KEY="0x..."
    RPC_URL="https://rpc.gnosischain.com"
    
    # Optional customization
    GROUP_NAME="MyCustomGroup"
    GROUP_SYMBOL="MCG"
    SERVICE_ADDRESS="0x..."
    FEE_COLLECTION_ADDRESS="0x..."
    ```

2. Run the deployment script:
    ```bash
    forge script script/DeployCustomGroupFactory.s.sol --broadcast --rpc-url $RPC_URL --private-key $PRIVATE_KEY
    ```

3. The script will deploy:
    - **CustomGroupFactory**: Factory for creating custom groups
    - **Complete Custom Group**: Group with TieredMintPolicy
    - **Supporting Contracts**: Treasury, MintHandler, etc.
    - **Initial Members**: With configurable tier limits

#### Example Deployment Output:
```
CustomGroupFactory deployed at: 0xfaeB82D3eb94ffD59f53c80cf13B5aAADcE30ef6
Custom Group: 0xf1DCa3600444517470051D51dfcf67298575E741
TieredMintPolicy: 0x7aA33D219E6A7CC32F2ed5de489092B72336B4c3
✅ Ready for use with flexible tier limits!
```

### Optionally, verifying your contracts

Note, as we are looking for redundant deterministic deployments, it is likely for `rc-v1.0.0-beta` that your deployment will already be recognised by the block explorers.

However, in case that is not the case, below are instructions to help you get started

#### Gnosis Blockscout

You will need to set a `BLOCKSCOUT_API_KEY` set in the `.env` file. Go to Blockscout.com to configure your account and get an API key.

An easy way to verify the contracts on `gnosis.blockscout.com` is to run the same deployment 
on Chiado testnet (see instructions above). You will need to add a private key with testnet xdai funding on Chiado to the `.env` file.
The Chiado deployment script will attempt to directly verify as it is deploying the contracts to Chiado through blockscout. This can intermittently fail, so we don't use these options for the mainnet deployment script. However, on Chiado, should this fail you can run it a second time. Once a contract is verified on Chaido it will also be recognised on Blockscout Gnosis Chain.

### Gnosisscan

WIP: there is a `verifyDeployment.sh` script which aims to verify through the gnosisscan.io API, however it has a bug where Gnosisscan does not receive the correct EVM version `cancun` and compilation on their side will fail for Hub.sol.

Manually verifying on gnosisscan.io can be done, by going to your deployed address and following the instructions there.
The required parameters are listed above in the deployment section. However to obtain a single "flattened source code file" (recommended), you can use forge as follows, eg. for Hub.sol from the project root:

```
forge flatten ./src/hub/Hub.sol -o flattened_hub.sol
```

### Sourcify

(later), might also help with gnosisscan.io if they cooperate.

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the [AGPL-3.0 License](LICENSE).

## Disclaimer

This project is currently under active development and should be considered in beta stage. While the contracts for Circles v2 have undergone both internal and external reviews (reports available in the `/reviews` directory), users should be aware of the following:

- **Caution for Production Use**: This software is in beta stage. Use in production environments should be approached with caution and only after thorough review, testing, and appropriate risk assessment.
- **As-Is Basis**: The software is provided "as-is" without any warranties, express or implied.
- **No Liability**: The developers and contributors of this project shall not be held liable for any damages or losses arising from the use of this software.
- **License**: This project is released under the GNU Affero General Public License v3.0 (AGPL-3.0). Users must comply with the terms of this license when using, modifying, or distributing the software.
- **Security**: While efforts have been made to ensure the security of the contracts, users should conduct their own security audits before any significant use.
- **Updates**: This software may undergo significant changes. Users are advised to regularly check for updates and review the changelog.

By using this software, you acknowledge that you have read this disclaimer, understand its contents, and agree to its terms.

## 🌐 **About Circles Protocol**

This custom group implementation is built on top of [Circles Protocol v2](https://github.com/aboutcircles/circles-contracts-v2), a decentralized protocol for creating and distributing fair and social money through personal currencies.

### **Core Circles Concepts**
- **Personal Currencies**: Each individual can mint their own currency
- **Trust Networks**: Currencies become valuable through trust relationships
- **Demurrage**: 7% annual cost encouraging circulation and equity
- **Groups**: Collective currencies with custom mint policies (like this project!)

### **Why Custom Groups?**
The standard Circles protocol uses unlimited minting for groups. This custom implementation adds:
- **Flexible tier limits**: Any positive number as max CRC
- **Individual control**: Different limits per member
- **Dynamic management**: Update limits anytime
- **Full compatibility**: Works with existing Circles infrastructure

## 🤝 **Contributing**

Contributions are welcome! Please feel free to submit a Pull Request.

### **Areas for Contribution**
- Additional mint policy types
- UI integration improvements
- Gas optimization
- Additional testing scenarios
- Documentation improvements

## 📞 **Contact & Support**

- **GitHub Issues**: [Report bugs or request features](https://github.com/pedritinio/circles-custumGroup/issues)
- **Original Circles Protocol**: [aboutcircles.com](https://aboutcircles.com)
- **Circles Documentation**: [aboutcircles.github.io](https://aboutcircles.github.io/circles-contracts-v2/)

## 🙏 **Acknowledgments**

Built with ❤️ on top of the amazing work by the Circles team:
- **About Circles** <support@aboutcircles.com>
- **Ben Bollen** <benjamin.bollen@gnosis.io>
- **Circles Protocol v2** contributors
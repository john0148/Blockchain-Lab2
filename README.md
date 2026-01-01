# Thông tin sinh viên
- **Họ và tên**: Le Quang Khai
- **MSSV**: 22120148

# Decentralized Staking DApp - Speed Run Ethereum Challenge
## Mục tiêu bài tập

Xây dựng một ứng dụng phi tập trung (DApp) cho phép người dùng stake ETH theo cơ chế:
- Nếu đạt được ngưỡng (threshold) trước deadline → Chuyển toàn bộ ETH sang contract khác
- Nếu không đạt ngưỡng → Cho phép người dùng withdraw lại tiền

## Công nghệ sử dụng

- **Smart Contract**: Solidity 0.8.20
- **Framework**: Hardhat
- **Frontend**: Next.js + React + TypeScript
- **Blockchain**: Ethereum (Local Hardhat Network & Sepolia Testnet)
- **Tools**: Scaffold-ETH 2

## Yêu cầu hệ thống

Trước khi bắt đầu, đảm bảo máy tính đã cài đặt:

- Node.js (>= v20.18.3) - [Download](https://nodejs.org/)
- Yarn (v1 hoặc v2+) - [Installation Guide](https://yarnpkg.com/getting-started/install)
- Git - [Download](https://git-scm.com/downloads)
- MetaMask hoặc ví Ethereum khác

## Hướng dẫn cài đặt và chạy project

### Bước 1: Clone repository

```bash
# Clone project từ GitHub
git clone https://github.com/john0148/Blockchain-Lab2
cd challenge-decentralized-staking
```

### Bước 2: Cài đặt dependencies

```bash
# Cài đặt tất cả packages cần thiết
yarn install
```

Quá trình này sẽ mất vài phút để tải và cài đặt tất cả dependencies.

### Bước 3: Khởi động local blockchain

Mở terminal thứ nhất và chạy:

```bash
yarn chain
```

**Kết quả mong đợi:**
- Local Hardhat Network sẽ khởi động
- Hiển thị danh sách 20 accounts với private keys
- Mỗi account có 10,000 ETH để test
- Network chạy tại `http://127.0.0.1:8545/`

### Bước 4: Deploy smart contracts

Mở terminal thứ hai và chạy:

```bash
yarn deploy
```

**Kết quả mong đợi:**
- Contract `ExampleExternalContract` được deploy
- Contract `Staker` được deploy
- Hiển thị địa chỉ của các contracts
- Contracts được tự động verify

### Bước 5: Khởi động frontend

Mở terminal thứ ba và chạy:

```bash
yarn start
```

**Kết quả mong đợi:**
- Frontend server khởi động tại `http://localhost:3000`
- Tự động mở trình duyệt

### Bước 6: Connect MetaMask với Local Network

1. Mở MetaMask extension
2. Click vào network dropdown (góc trên bên trái)
3. Chọn "Add Network" → "Add a network manually"
4. Nhập thông tin:
   - **Network Name**: Hardhat Local
   - **RPC URL**: `http://127.0.0.1:8545`
   - **Chain ID**: `31337`
   - **Currency Symbol**: ETH
5. Click "Save"

### Bước 7: Import test account vào MetaMask

1. Copy một private key từ terminal chạy `yarn chain` (bước 3)
2. Trong MetaMask: Click icon account → "Import Account"
3. Paste private key
4. Account sẽ có sẵn 10,000 ETH để test

## Hướng dẫn sử dụng DApp

### Test Case 1: Stake thành công (đạt threshold)

**Bước 1:** Truy cập `http://localhost:3000`

**Bước 2:** Connect wallet (MetaMask) với DApp

**Bước 3:** Stake ETH
- Nhập số lượng ETH (ví dụ: 1 ETH)
- Click button "Stake"
- Confirm transaction trong MetaMask

**Bước 4:** Kiểm tra balance
- Balance của bạn sẽ hiển thị trên UI
- Contract balance sẽ tăng lên

**Bước 5:** Xem Stake Events
- Navigate đến tab "Stake Events" hoặc "All Stakings"
- Tất cả events sẽ được hiển thị trong bảng

**Bước 6:** Đợi deadline (hoặc fast-forward time trong test)
- TimeLeft sẽ đếm ngược
- Có thể click "Grab funds from faucet" để trigger block mới và update time

**Bước 7:** Execute contract
- Sau khi deadline hết
- Click button "Execute"
- Nếu balance >= threshold (1 ETH): Funds sẽ được transfer sang ExampleExternalContract

**Bước 8:** Verify trên Debug Contracts
- Navigate đến tab "Debug Contracts"
- Kiểm tra `ExampleExternalContract.completed()` = `true`
- Kiểm tra balance của ExampleExternalContract

### Test Case 2: Stake không thành công (không đạt threshold) → Withdraw

**Bước 1:** Deploy lại contracts

```bash
yarn deploy --reset
```

**Bước 2:** Stake số lượng nhỏ (< 1 ETH)
- Ví dụ: 0.5 ETH

**Bước 3:** Đợi deadline hết

**Bước 4:** Execute
- Click "Execute"
- Do không đạt threshold → `openForWithdraw` = true

**Bước 5:** Withdraw funds
- Click button "Withdraw"
- Confirm transaction
- ETH sẽ được trả lại cho bạn (trừ gas fee)

**Bước 6:** Verify
- Balance của bạn trong contract = 0
- ETH đã về lại ví của bạn

## Chạy automated tests

```bash
yarn test
```

**Kết quả mong đợi:**
- Should deploy ExampleExternalContract
- Should deploy Staker
- Balance should go up when you stake()
- If enough is staked and time has passed, you should be able to complete
- Should redeploy Staker, stake, not get enough, and withdraw

## Cấu trúc Smart Contract

### Contract: Staker.sol

```solidity
contract Staker {
    // State Variables
    mapping(address => uint256) public balances;
    uint256 public constant threshold = 1 ether;
    uint256 public deadline;
    bool public openForWithdraw;
    
    // Events
    event Stake(address indexed staker, uint256 amount);
    
    // Modifier
    modifier notCompleted() { ... }
    
    // Functions
    function stake() public payable notCompleted { ... }
    function execute() public notCompleted { ... }
    function withdraw() public notCompleted { ... }
    function timeLeft() public view returns (uint256) { ... }
    receive() external payable { ... }
}
```

### Các chức năng chính:

1. **stake()**: Thu thập ETH từ users, cập nhật balances, emit events
2. **execute()**: Sau deadline, nếu đạt threshold thì complete, nếu không thì mở withdraw
3. **withdraw()**: Cho phép users rút ETH nếu không đạt threshold
4. **timeLeft()**: Trả về thời gian còn lại đến deadline
5. **receive()**: Tự động gọi stake() khi nhận ETH

### Security Features:

- **Reentrancy Protection**: Checks-Effects-Interactions pattern
- **Access Control**: Modifier `notCompleted`
- **Input Validation**: Kiểm tra deadline, openForWithdraw, balance
- **No Fund Trapped**: Tất cả ETH có thể được withdraw hoặc transferred

## Deploy lên Testnet (Sepolia)

### Bước 1: Tạo deployer account

```bash
yarn generate
```

Lệnh này tạo một mnemonic mới và lưu vào file `.env`

### Bước 2: Kiểm tra deployer address

```bash
yarn account
```

Copy địa chỉ deployer để gửi ETH test

### Bước 3: Lấy Sepolia ETH từ faucet

Truy cập các faucet sau để lấy test ETH:
- [Alchemy Sepolia Faucet](https://www.alchemy.com/faucets/ethereum-sepolia)
- [Sepolia PoW Faucet](https://sepolia-faucet.pk910.de/)
- [Infura Sepolia Faucet](https://www.infura.io/faucet/sepolia)

Gửi ít nhất 0.1 ETH đến deployer address

### Bước 4: Cấu hình network

Mở file `packages/hardhat/hardhat.config.ts`:

```typescript
const config: HardhatUserConfig = {
  defaultNetwork: "sepolia", // Thay đổi từ "localhost" sang "sepolia"
  // ...
};
```

### Bước 5: Update deadline (quan trọng!)

Mở file `packages/hardhat/contracts/Staker.sol`:

```solidity
// Thay đổi từ 30 seconds sang 72 hours
uint256 public deadline = block.timestamp + 72 hours;
```

### Bước 6: Deploy lên Sepolia

```bash
yarn deploy --network sepolia
```

**Kết quả:**
- Contracts được deploy lên Sepolia testnet
- Lưu lại contract addresses

### Bước 7: Verify contracts trên Etherscan

```bash
yarn verify --network sepolia
```

Sau khi verify thành công, bạn có thể xem source code trên [Sepolia Etherscan](https://sepolia.etherscan.io/)

### Bước 8: Cấu hình frontend cho Sepolia

Mở file `packages/nextjs/scaffold.config.ts`:

```typescript
const scaffoldConfig = {
  targetNetworks: [chains.sepolia], // Thay đổi từ chains.hardhat
  // ...
};
```

### Bước 9: Deploy frontend lên Vercel

```bash
# Login vào Vercel (chỉ cần làm 1 lần)
yarn vercel:login

# Deploy frontend
yarn vercel
```

Vercel sẽ cung cấp một URL public (ví dụ: `https://your-app.vercel.app`)

### Bước 10: Test trên Sepolia

1. Truy cập URL Vercel của bạn
2. Connect MetaMask (chọn Sepolia network)
3. Test các chức năng stake/execute/withdraw
4. Verify trên Etherscan

## Demo và Screenshots

### Local Development
- Screenshot giao diện chính
- Screenshot quá trình stake
- Screenshot events table
- Screenshot debug contracts

### Sepolia Testnet
- Screenshot contract trên Etherscan (verified)
- Screenshot transactions trên Etherscan
- Screenshot frontend deployed trên Vercel
- Screenshot MetaMask transactions

## Troubleshooting

### Lỗi thường gặp:

**1. "Chain not configured"**
- Giải pháp: Kiểm tra lại cấu hình network trong `hardhat.config.ts`

**2. "Insufficient funds"**
- Giải pháp: Lấy thêm ETH từ faucet hoặc grab funds trong local

**3. "Nonce too high"**
- Giải pháp: Reset MetaMask account (Settings → Advanced → Clear activity tab data)

**4. "Contract not deployed"**
- Giải pháp: Chạy lại `yarn deploy --reset`

**5. Frontend không connect được**
- Giải pháp: Kiểm tra network trong MetaMask và scaffold.config.ts phải giống nhau

## Tài liệu tham khảo

- [Scaffold-ETH 2 Documentation](https://docs.scaffoldeth.io/)
- [Solidity Documentation](https://docs.soliditylang.org/)
- [Hardhat Documentation](https://hardhat.org/docs)
- [Speed Run Ethereum](https://speedrunethereum.com/)
- [Solidity by Example](https://solidity-by-example.org/)

## Kiến thức đạt được

Qua bài tập này, em đã học được:

1. **Smart Contract Development**
   - Viết và deploy smart contracts với Solidity
   - Sử dụng payable functions để nhận ETH
   - Implement state machine logic
   - Events và event emission
   - Modifiers để access control

2. **Security Best Practices**
   - Reentrancy attack prevention
   - Checks-Effects-Interactions pattern
   - Input validation
   - Preventing fund trapping

3. **DApp Development**
   - Kết nối frontend với smart contracts
   - Tương tác với blockchain qua Web3
   - Handle wallet connection (MetaMask)
   - Display on-chain data và events

4. **Testing & Deployment**
   - Viết và chạy automated tests
   - Deploy lên local network và testnet
   - Verify contracts trên Etherscan
   - Deploy frontend lên production (Vercel)
---

# 🏵 Token Vendor Challenge - Speed Run Ethereum

[![Solidity](https://img.shields.io/badge/Solidity-0.8.4-blue.svg)](https://docs.soliditylang.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Ethereum](https://img.shields.io/badge/Ethereum-Sepolia-purple.svg)](https://sepolia.etherscan.io/)

> **Bài tập cá nhân**: SpeedRunEthereum - Challenge #2: Token Vendor
> 
> **Mục tiêu**: Xây dựng một hệ thống ERC20 token và vendor contract để mua/bán token trên blockchain Ethereum.

## Giới thiệu

Challenge này yêu cầu xây dựng:

1. **YourToken.sol**: Smart contract ERC20 token kế thừa từ OpenZeppelin
2. **Vendor.sol**: Smart contract hoạt động như máy bán hàng tự động (vending machine) để:
   - Mua tokens bằng ETH
   - Bán tokens lại để nhận ETH
3. **Frontend**: Giao diện web cho phép người dùng tương tác với contracts

**Kỹ năng học được:**
- Tạo và triển khai ERC20 token
- Contract-to-contract interactions
- ERC20 approve pattern
- Ownership management với Ownable
- Deploy và verify smart contracts
- Frontend integration với blockchain

---

## Yêu cầu hệ thống

Trước khi bắt đầu, đảm bảo máy tính đã cài đặt:

- **Node.js** >= v20.18.3 ([Download](https://nodejs.org/))
- **Yarn** v1 hoặc v2+ ([Install Guide](https://yarnpkg.com/getting-started/install))
- **Git** ([Download](https://git-scm.com/downloads))
- **MetaMask** browser extension ([Install](https://metamask.io/))
- **Code Editor** (VS Code, Cursor, v.v.)

---

## Cài đặt

### Clone project từ Speed Run Ethereum

```bash
# Tạo project từ template
npx create-eth@1.0.2 -e challenge-token-vendor challenge-token-vendor

# Di chuyển vào thư mục project
cd challenge-token-vendor

# Cài đặt dependencies (tự động chạy khi tạo project)
# Nếu cần cài lại: yarn install
```

---

## Cấu trúc dự án

```
challenge-token-vendor/
├── packages/
│   ├── hardhat/              # Smart contracts
│   │   ├── contracts/
│   │   │   ├── YourToken.sol
│   │   │   └── Vendor.sol
│   │   ├── deploy/
│   │   │   ├── 00_deploy_your_token.ts
│   │   │   └── 01_deploy_vendor.ts
│   │   └── test/
│   │       └── Challenge.ts
│   └── nextjs/               # Frontend
│       ├── app/
│       │   ├── token-vendor/
│       │   └── events/
│       └── scaffold.config.ts
├── README.md
└── package.json
```

---

## Hướng dẫn chạy

### Bước 1: Chạy local blockchain

Mở terminal **thứ nhất** và chạy:

```bash
cd challenge-token-vendor
yarn chain
```

**Kết quả mong đợi:**
- Hardhat local network khởi động
- Hiển thị danh sách accounts với private keys
- Listen ở `http://127.0.0.1:8545`

![Chain running screenshot](./screenshots/01-chain-running.png)

---

### Bước 2: Deploy contracts locally

Mở terminal **thứ hai** và chạy:

```bash
cd challenge-token-vendor
yarn deploy
```

**Kết quả mong đợi:**
- YourToken contract deployed
- Vendor contract deployed
- 1000 tokens transferred to Vendor
- Ownership transferred to frontend address

![Deploy local screenshot](./screenshots/02-deploy-local.png)

**Lưu ý**: Nếu sửa code contracts, chạy lại với flag `--reset`:
```bash
yarn deploy --reset
```

---

### Bước 3: Chạy frontend

Mở terminal **thứ ba** và chạy:

```bash
cd challenge-token-vendor
yarn start
```

Truy cập: **http://localhost:3000**

**Kết quả mong đợi:**
- Frontend hiển thị đầy đủ
- Kết nối với local network
- Hiển thị balance của YourToken và Vendor

![Frontend screenshot](./screenshots/03-frontend.png)

---

### Bước 4: Test local

#### 4.1. Test qua Debug Contracts tab

Truy cập: **http://localhost:3000/debug**

**Test YourToken contract:**
1. Kiểm tra `balanceOf()` của Vendor address → phải có **1000 tokens**
2. Test `transfer()` để chuyển tokens cho địa chỉ khác

**Test Vendor contract:**
1. Test `buyTokens()` với amount ETH (ví dụ: 0.1 ETH)
2. Kiểm tra balance sau khi mua
3. Test `approve()` trên YourToken cho Vendor address
4. Test `sellTokens()` để bán tokens lại
5. Test `withdraw()` với owner account

![Debug contracts screenshot](./screenshots/04-debug-contracts.png)

#### 4.2. Test qua UI

**Mua tokens:**
1. Nhập số lượng tokens muốn mua
2. Click "Buy Tokens"
3. Confirm transaction trong MetaMask
4. Kiểm tra balance tăng lên

![Buy tokens screenshot](./screenshots/05-buy-tokens.png)

**Bán tokens:**
1. Click "Approve" để cho phép Vendor lấy tokens
2. Nhập số lượng tokens muốn bán
3. Click "Sell Tokens"
4. Confirm transaction
5. Kiểm tra nhận được ETH

![Sell tokens screenshot](./screenshots/06-sell-tokens.png)

#### 4.3. Chạy automated tests

```bash
yarn test
```

**Kết quả mong đợi:**
- All tests passed
- Không có test nào failed

![Test results screenshot](./screenshots/07-test-results.png)

---

### Bước 5: Deploy lên Sepolia testnet

#### 5.1. Tạo deployer account

```bash
yarn generate
```

**Lưu ý**: Lưu lại seed phrase! Đây là account sẽ deploy contracts.

#### 5.2. Xem địa chỉ deployer

```bash
yarn account
```

Copy địa chỉ deployer hiển thị.

#### 5.3. Nạp ETH vào deployer

**Cách 1: Sử dụng faucet**

Truy cập một trong các faucet sau và paste địa chỉ deployer:
- https://sepoliafaucet.com/
- https://www.alchemy.com/faucets/ethereum-sepolia
- https://cloud.google.com/application/web3/faucet/ethereum/sepolia

Claim **0.1 ETH** (hoặc ít nhất 0.02 ETH)

![Faucet screenshot](./screenshots/08-faucet.png)

**Cách 2: Transfer từ MetaMask**

Nếu đã có ETH trong MetaMask:
1. Mở MetaMask
2. Chọn network **Sepolia**
3. Click "Send"
4. Paste địa chỉ deployer
5. Gửi 0.02 ETH

#### 5.4. Kiểm tra balance

```bash
yarn account
```

Đảm bảo balance > 0 ETH

![Account balance screenshot](./screenshots/09-account-balance.png)

#### 5.5. Cấu hình network

Mở file `packages/hardhat/hardhat.config.ts`:

```typescript
// Tìm dòng này và sửa thành:
const defaultNetwork = "sepolia";
```

#### 5.6. Deploy contracts

```bash
yarn deploy --network sepolia
```

**Lưu ý**: 
- Quá trình này mất khoảng 2-5 phút
- Lưu lại địa chỉ contracts sau khi deploy

![Deploy Sepolia screenshot](./screenshots/10-deploy-sepolia.png)

**Addresses đã deploy:**
```
YourToken: 0x... (thay bằng địa chỉ thực tế)
Vendor: 0x... (thay bằng địa chỉ thực tế)
```

---

### Bước 6: Deploy frontend lên Vercel

#### 6.1. Cấu hình frontend network

Mở file `packages/nextjs/scaffold.config.ts`:

```typescript
import { chains } from "@account-kit/react";

const scaffoldConfig = {
  targetNetworks: [chains.sepolia],
  // ... các config khác
} as const;
```

#### 6.2. Login Vercel

```bash
yarn vercel:login
```

Đăng nhập bằng email, GitHub hoặc GitLab.

#### 6.3. Deploy

```bash
# Deploy to preview
yarn vercel

# Hoặc deploy to production
yarn vercel --prod
```

**Kết quả mong đợi:**
- Vercel CLI hiển thị URL deployment
- Ví dụ: `https://challenge-token-vendor-abc123.vercel.app`

![Vercel deploy screenshot](./screenshots/11-vercel-deploy.png)

**Live app URL**: https://your-app.vercel.app (thay bằng URL thực tế)

---

### Bước 7: Verify contracts

```bash
yarn verify --network sepolia
```

**Kết quả mong đợi:**
- YourToken verified on Etherscan
- Vendor verified on Etherscan

![Verify screenshot](./screenshots/12-verify.png)

**Etherscan links:**
- YourToken: https://sepolia.etherscan.io/address/0x... (thay địa chỉ thực tế)
- Vendor: https://sepolia.etherscan.io/address/0x... (thay địa chỉ thực tế)

---

## Smart Contracts

### YourToken.sol

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract YourToken is ERC20 {
    constructor() ERC20("Your Token", "YTK") {
        _mint(msg.sender, 1000 * 10 ** 18);
    }
}
```

**Chức năng:**
- Kế thừa ERC20 standard từ OpenZeppelin
- Mint 1000 tokens cho deployer khi khởi tạo
- Symbol: YTK

### Vendor.sol

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

import "./YourToken.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract Vendor is Ownable {
    YourToken public yourToken;
    uint256 public constant tokensPerEth = 100;

    event BuyTokens(address buyer, uint256 amountOfETH, uint256 amountOfTokens);
    event SellTokens(address seller, uint256 amountOfTokens, uint256 amountOfETH);

    constructor(address tokenAddress) Ownable(msg.sender) {
        yourToken = YourToken(tokenAddress);
    }

    function buyTokens() public payable {
        require(msg.value > 0, "Send ETH to buy tokens");
        uint256 amountOfTokens = msg.value * tokensPerEth;
        yourToken.transfer(msg.sender, amountOfTokens);
        emit BuyTokens(msg.sender, msg.value, amountOfTokens);
    }

    function sellTokens(uint256 tokenAmount) public {
        require(tokenAmount > 0, "Specify an amount greater than zero");
        uint256 ethAmount = tokenAmount / tokensPerEth;
        require(address(this).balance >= ethAmount, "Vendor has insufficient ETH");
        
        yourToken.transferFrom(msg.sender, address(this), tokenAmount);
        (bool sent, ) = msg.sender.call{value: ethAmount}("");
        require(sent, "Failed to send ETH");
        
        emit SellTokens(msg.sender, tokenAmount, ethAmount);
    }

    function withdraw() public onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "No ETH to withdraw");
        (bool sent, ) = owner().call{value: balance}("");
        require(sent, "Failed to send ETH");
    }
}
```

**Chức năng:**
- `buyTokens()`: Mua tokens bằng ETH với tỷ lệ 100 tokens/ETH
- `sellTokens()`: Bán tokens lại để nhận ETH
- `withdraw()`: Owner rút ETH từ vendor (only owner)
- Emit events cho mỗi giao dịch

---

# Dice Game Challenge - Hướng Dẫn Hoàn Chỉnh

## Tổng Quan

Challenge này dạy bạn về **lỗ hổng randomness** trong smart contracts và cách exploit nó.

### Vấn Đề
DiceGame contract sử dụng `blockhash` để tạo số ngẫu nhiên - đây là phương pháp **KHÔNG AN TOÀN** vì:
- Tất cả dữ liệu trên blockchain đều public
- Có thể dự đoán kết quả trong cùng một transaction

## Phân Tích DiceGame Contract

### Cách Tạo Số Ngẫu Nhiên (DiceGame.sol lines 28-30)

```solidity
bytes32 prevHash = blockhash(block.number - 1);
bytes32 hash = keccak256(abi.encodePacked(prevHash, address(this), nonce));
uint256 roll = uint256(hash) % 16;
```

**Các thành phần:**
1. `blockhash(block.number - 1)` - Hash của block trước đó (PUBLIC)
2. `address(this)` - Địa chỉ DiceGame contract (PUBLIC)
3. `nonce` - Biến đếm số lần roll (PUBLIC - có thể đọc)

**Kết quả:** 
- `roll` từ 0-15
- **THẮNG** nếu roll ≤ 5 (6/16 = 37.5% cơ hội)
- **THUA** nếu roll > 5

## Chiến Lược Exploit

### RiggedRoll Contract làm gì?

1. **Dự đoán chính xác số roll** bằng cách tính toán GIỐNG HỆT DiceGame
2. **Chỉ gọi rollTheDice()** khi chắc chắn thắng (roll ≤ 5)
3. **Revert transaction** nếu không thắng → không mất tiền

### Code Chi Tiết

```solidity
function riggedRoll() public {
    // 1. Kiểm tra balance đủ để roll
    require(address(this).balance >= 0.002 ether, "Insufficient balance");

    // 2. Dự đoán kết quả CHÍNH XÁC như DiceGame
    bytes32 prevHash = blockhash(block.number - 1);
    bytes32 hash = keccak256(
        abi.encodePacked(prevHash, address(diceGame), diceGame.nonce())
    );
    uint256 roll = uint256(hash) % 16;

    // 3. Chỉ tiếp tục nếu thắng, nếu không sẽ revert
    require(roll <= 5, "Not a winning roll, reverting");

    // 4. Gọi rollTheDice() - chắc chắn 100% thắng!
    diceGame.rollTheDice{value: 0.002 ether}();
}
```

### Tại Sao Hoạt Động?

**Cùng Block, Cùng Transaction:**
- RiggedRoll và DiceGame đều sử dụng `blockhash(block.number - 1)` 
- Trong cùng transaction → cùng block number → cùng prevHash
- Cùng address(diceGame) và nonce → **kết quả giống hệt nhau**

## Các Chức Năng Đã Implement

### 1. `receive()` Function
```solidity
receive() external payable {}
```
- Cho phép contract nhận ETH từ faucet

### 2. `riggedRoll()` Function
- Dự đoán số roll
- Chỉ gọi rollTheDice() khi thắng
- Revert nếu không thắng

### 3. `withdraw()` Function
```solidity
function withdraw(address _addr, uint256 _amount) public onlyOwner {
    require(_amount <= address(this).balance, "Insufficient balance");
    (bool sent, ) = _addr.call{value: _amount}("");
    require(sent, "Failed to send Ether");
}
```
- Chỉ owner mới rút được tiền (security)
- Rút tiền thưởng về địa chỉ của bạn

## Hướng Dẫn Sử Dụng

### Bước 1: Deploy Contracts
```bash
# Terminal 1: Start local blockchain
yarn chain

# Terminal 2: Deploy contracts
cd challenge-dice-game
yarn deploy

# Terminal 3: Start frontend
cd challenge-dice-game
yarn start
```

### Bước 2: Test Locally

1. **Mở http://localhost:3000**
2. **Click Faucet** để lấy ETH cho địa chỉ của bạn
3. **Click Faucet** lần nữa và gửi ETH cho RiggedRoll contract
4. **Click "Rigged Roll!"** button

**Kết quả mong đợi:**
- Mỗi lần click → Luôn thắng (vì chỉ roll khi chắc chắn)
- Tiền thưởng vào RiggedRoll contract
- Có thể withdraw về địa chỉ của bạn

### Bước 3: Withdraw Tiền Thưởng

Vào tab **Debug Contracts** → RiggedRoll:
```
withdraw(address: YOUR_ADDRESS, amount: AMOUNT_IN_WEI)
```

### Bước 4: Deploy Lên Testnet (Optional)

1. **Generate deployer address:**
```bash
yarn generate
```

2. **Fund deployer:**
```bash
yarn account  # Xem địa chỉ
# Gửi ETH từ faucet: https://sepoliafaucet.com/
```

3. **Deploy:**
```bash
yarn deploy --network sepolia
```

4. **Update frontend config:**
```typescript
// packages/nextjs/scaffold.config.ts
targetNetworks: [chains.sepolia]
```

5. **Deploy frontend:**
```bash
yarn vercel
```

6. **Verify contracts:**
```bash
yarn verify --network sepolia
```

## Bài Học Quan Trọng

### Không Nên Làm
- Dùng `blockhash` để tạo random trong production
- Dùng `block.timestamp`, `block.difficulty` để random
- Tin tưởng vào bất kỳ dữ liệu on-chain nào cho randomness

### Nên Làm
- **Chainlink VRF** (Verifiable Random Function)
- **Commit-Reveal Scheme**
- **External Oracles**
- **Drand** (Distributed Randomness)

## Security Notes

### Tại Sao RiggedRoll An Toàn?
1. **onlyOwner modifier** trên withdraw() → chỉ owner rút được tiền
2. **require checks** → đảm bảo đủ balance
3. **Revert mechanism** → không mất tiền khi không thắng

### Owner Management
Deploy script tự động set deployer làm owner:
```typescript
// 01_deploy_riggedRoll.ts
const deployerAddress = accounts[0].address;
// Contract constructor: Ownable(msg.sender)
```

## Test Cases

### Test 1: Roll Khi Không Đủ Balance
```
Should revert: "Insufficient balance to roll"
```

### Test 2: Roll Khi Sẽ Thua
```
Should revert: "Not a winning roll, reverting"
```

### Test 3: Roll Khi Sẽ Thắng
```
Should succeed and win prize
Prize should transfer to RiggedRoll contract
```

### Test 4: Withdraw By Non-Owner
```
Should revert: "OwnableUnauthorizedAccount"
```

### Test 5: Withdraw By Owner
```
Should succeed
ETH should transfer to specified address
```

# DEX (Decentralized Exchange) - SpeedRunEthereum

> **Bài tập cá nhân:** Xây dựng sàn giao dịch phi tập trung (DEX) sử dụng Automated Market Maker (AMM)

## Mục Tiêu Challenge

Xây dựng một DEX đơn giản cho phép:
- Swap giữa ETH và ERC20 token (BALLOONS - $BAL)
- Thêm/rút liquidity từ pool
- Tính giá tự động dựa trên công thức AMM (x * y = k)
- Thu phí giao dịch 0.3% cho liquidity providers

## Tech Stack

- **Smart Contracts:** Solidity 0.8.20
- **Development Framework:** Hardhat
- **Frontend:** Next.js + React
- **Blockchain:** Ethereum Sepolia Testnet
- **Libraries:** OpenZeppelin, Ethers.js

## Cấu Trúc Project

```
challenge-dex/
├── packages/
│   ├── hardhat/
│   │   ├── contracts/
│   │   │   ├── DEX.sol          # Smart contract chính (ĐÃ IMPLEMENT)
│   │   │   └── Balloons.sol     # ERC20 token
│   │   ├── deploy/
│   │   │   └── 00_deploy_dex.ts # Script deploy
│   │   ├── test/
│   │   │   └── DEX.ts          # Test cases
│   │   └── hardhat.config.ts   # Config mạng
│   └── nextjs/
│       ├── app/
│       │   └── dex/            # DEX interface
│       └── scaffold.config.ts  # Frontend config
├── screenshots/                 # Screenshots minh chứng
└── README.md                   # File này
```

## Hướng Dẫn Chạy Code Từng Bước

### Bước 1: Cài Đặt Môi Trường

#### 1.1. Yêu Cầu Hệ Thống
```bash
# Kiểm tra phiên bản
node --version    # Cần >= v20.18.3
yarn --version    # Cần v1.x hoặc v2+
git --version     # Bất kỳ version nào
```

#### 1.2. Clone Project
```bash
# Tạo project từ template
npx create-eth@1.0.2 -e challenge-dex challenge-dex

# Di chuyển vào thư mục
cd challenge-dex

# Cài đặt dependencies
yarn install
```

### Bước 2: Copy Smart Contracts

#### 2.1. Copy DEX.sol đã implement
```bash
# Copy file DEX.sol vào contracts/
cp /path/to/DEX.sol packages/hardhat/contracts/DEX.sol
```

**Nội dung DEX.sol:** (Xem file đính kèm)

#### 2.2. Copy Deploy Script
```bash
# Copy deploy script
cp /path/to/00_deploy_dex_TESTNET.ts packages/hardhat/deploy/00_deploy_dex.ts
```

**Lưu ý:** Đã điều chỉnh init liquidity xuống 0.03 ETH phù hợp với testnet.

### Bước 3: Chạy Local Development

#### 3.1. Terminal 1 - Start Local Blockchain
```bash
yarn chain
```
**Output mong đợi:**
```
Started HTTP and WebSocket JSON-RPC server at http://127.0.0.1:8545/
```

#### 3.2. Terminal 2 - Deploy Contracts Locally
```bash
cd challenge-dex
yarn deploy
```
**Output mong đợi:**
```
deploying "Balloons"... deployed at 0x...
deploying "DEX"... deployed at 0x...
DEX initialized successfully!
Total Liquidity: 0.03 ETH
```

#### 3.3. Terminal 3 - Start Frontend
```bash
cd challenge-dex
yarn start
```
**Output mong đợi:**
```
ready - started server on 0.0.0.0:3000
```

#### 3.4. Truy Cập Ứng Dụng
Mở trình duyệt tại: **http://localhost:3000**

### Bước 4: Test Locally

#### 4.1. Chạy Automated Tests
```bash
yarn test
```

**Output mong đợi:** Tất cả tests PASS
```
  ✓ Should deploy contracts
  ✓ Should calculate the price correctly
  ✓ Should be able to send 1 Ether to DEX
  ✓ Should send less tokens after the first trade
  ✓ Should increase liquidity in the pool
  ✓ Should withdraw 1 ETH and 1 $BAL
  
  19 passing (5s)
```

#### 4.2. Test Thủ Công Trên Frontend

**a. Approve Tokens:**
1. Vào tab "Debug Contracts"
2. Contract: Balloons
3. Function: `approve`
   - spender: `<DEX_CONTRACT_ADDRESS>`
   - amount: `100000000000000000000` (100 BAL)
4. Click "Write"

**b. Swap ETH → BAL:**
1. Contract: DEX
2. Function: `ethToToken`
3. Value: `0.01` ETH
4. Click "Write"
5. Kiểm tra balance $BAL tăng

**c. Swap BAL → ETH:**
1. Function: `tokenToEth`
2. tokenInput: `1000000000000000000` (1 BAL)
3. Click "Write"

**d. Add Liquidity:**
1. Function: `deposit`
2. Value: `0.01` ETH
3. Kiểm tra liquidity tăng

**e. Remove Liquidity:**
1. Function: `withdraw`
2. amount: `10000000000000000` (0.01 LPT)
3. Kiểm tra nhận lại ETH và BAL

### Bước 5: Deploy Lên Sepolia Testnet

#### 5.1. Tạo Deployer Account
```bash
# Generate private key
yarn generate
```
**Lưu lại:** Seed phrase được tạo ra!

#### 5.2. Check Account Address
```bash
yarn account
```
**Output:**
```
Public address: 0x...
Balance: 0 ETH (Sepolia)
```

#### 5.3. Lấy Testnet ETH

**Sepolia Faucet Options:**
1. **Alchemy Faucet** (Recommended)
   - URL: https://sepoliafaucet.com
   - Login với Alchemy account (miễn phí)
   - Nhập address từ bước 5.2
   - Nhận: 0.5 ETH/ngày

2. **QuickNode Faucet**
   - URL: https://faucet.quicknode.com/ethereum/sepolia
   - Nhận: 0.05-0.1 ETH

**Verify balance sau khi nhận:**
```bash
yarn account
# Balance: 0.5 ETH (Sepolia)
```

#### 5.4. Deploy Lên Sepolia
```bash
yarn deploy --network sepolia
```

**Nhập password** khi được yêu cầu (để decrypt private key)

**Output mong đợi:**
```
deploying "Balloons" (tx: 0x...)... deployed at 0x6F4e8194b155b499Eb5aE7Ed1bA3E868c70D5983
deploying "DEX" (tx: 0x...)... deployed at 0xBa0DF5cCE0acbb7a8878be76F97f9cd937877A0E
Approving DEX...
INIT exchange...
DEX initialized successfully!
Total Liquidity: 0.03 ETH
```

**Lưu lại địa chỉ contracts:**
- Balloons: `0x6F4e8194b155b499Eb5aE7Ed1bA3E868c70D5983`
- DEX: `0xBa0DF5cCE0acbb7a8878be76F97f9cd937877A0E`

### Bước 6: Verify Contracts

#### 6.1. Get Etherscan API Key
1. Truy cập: https://etherscan.io/
2. Đăng ký account
3. My Profile → API Keys → Create API Key
4. Copy API key

#### 6.2. Add API Key vào .env
```bash
# Trong packages/hardhat/.env
ETHERSCAN_V2_API_KEY=your_api_key_here
```

#### 6.3. Verify Contracts
```bash
yarn verify --network sepolia
```

**Output mong đợi:**
```
Verifying Balloons...
Successfully verified contract Balloons on Etherscan.
https://sepolia.etherscan.io/address/0x6F4e...#code

Verifying DEX...
Successfully verified contract DEX on Etherscan.
https://sepolia.etherscan.io/address/0xBa0D...#code
```

### Bước 7: Deploy Frontend

#### 7.1. Update Frontend Config
```typescript
// packages/nextjs/scaffold.config.ts
const scaffoldConfig = {
  targetNetworks: [chains.sepolia], // Đổi từ hardhat → sepolia
  // ... rest of config
} as const;
```

#### 7.2. Test Locally với Sepolia
```bash
yarn start
```
- Kết nối wallet (MetaMask)
- Switch network sang Sepolia
- Test các functions

#### 7.3. Deploy lên Vercel

**Login Vercel:**
```bash
yarn vercel:login
```

**Deploy Preview:**
```bash
yarn vercel
```

**Deploy Production:**
```bash
yarn vercel --prod
```

**Output:**
```
Production: https://challenge-dex-xyz.vercel.app [deployed]
```

**Lưu lại URL production!**

### Bước 8: Test Trên Production

1. Mở URL: `https://challenge-dex-xyz.vercel.app`
2. Connect MetaMask wallet
3. Switch sang Sepolia network
4. Test tất cả functions:
   - Approve tokens
   - Swap ETH → BAL
   - Swap BAL → ETH
   - Add liquidity
   - Remove liquidity

## Giải Thích Code Chính

### 1. Smart Contract: DEX.sol

#### a. State Variables
```solidity
IERC20 token;                              // BAL token interface
uint256 public totalLiquidity;             // Tổng LPTs
mapping(address => uint256) public liquidity; // LPTs của từng user
```

#### b. Init Function
```solidity
function init(uint256 tokens) public payable returns (uint256) {
    require(totalLiquidity == 0, "DEX: init - already has liquidity");
    totalLiquidity = address(this).balance;
    liquidity[msg.sender] = totalLiquidity;
    require(token.transferFrom(msg.sender, address(this), tokens));
    return totalLiquidity;
}
```
**Chức năng:** Khởi tạo pool với ETH và BAL theo tỷ lệ 1:1

#### c. Price Function
```solidity
function price(uint256 xInput, uint256 xReserves, uint256 yReserves) 
    public pure returns (uint256 yOutput) 
{
    uint256 xInputWithFee = xInput * 997;  // Fee 0.3%
    uint256 numerator = xInputWithFee * yReserves;
    uint256 denominator = (xReserves * 1000) + xInputWithFee;
    return (numerator / denominator);
}
```
**Công thức AMM:**
```
yOutput = (xInput × 0.997 × yReserves) / (xReserves + xInput × 0.997)
```

#### d. ETH to Token Swap
```solidity
function ethToToken() public payable returns (uint256 tokenOutput) {
    require(msg.value > 0, "cannot swap 0 ETH");
    uint256 ethReserve = address(this).balance - msg.value;
    uint256 tokenReserve = token.balanceOf(address(this));
    tokenOutput = price(msg.value, ethReserve, tokenReserve);
    require(token.transfer(msg.sender, tokenOutput));
    emit EthToTokenSwap(msg.sender, tokenOutput, msg.value);
    return tokenOutput;
}
```

#### e. Token to ETH Swap
```solidity
function tokenToEth(uint256 tokenInput) public returns (uint256 ethOutput) {
    require(tokenInput > 0, "cannot swap 0 tokens");
    uint256 tokenReserve = token.balanceOf(address(this));
    ethOutput = price(tokenInput, tokenReserve, address(this).balance);
    require(token.transferFrom(msg.sender, address(this), tokenInput));
    (bool sent, ) = msg.sender.call{value: ethOutput}("");
    require(sent, "tokenToEth: revert in transferring eth");
    emit TokenToEthSwap(msg.sender, tokenInput, ethOutput);
    return ethOutput;
}
```

#### f. Deposit Liquidity
```solidity
function deposit() public payable returns (uint256 tokensDeposited) {
    require(msg.value > 0, "Must send value when depositing");
    uint256 ethReserve = address(this).balance - msg.value;
    uint256 tokenReserve = token.balanceOf(address(this));
    
    uint256 tokenDeposit = (msg.value * tokenReserve / ethReserve) + 1;
    uint256 liquidityMinted = msg.value * totalLiquidity / ethReserve;
    
    liquidity[msg.sender] += liquidityMinted;
    totalLiquidity += liquidityMinted;
    
    require(token.transferFrom(msg.sender, address(this), tokenDeposit));
    emit LiquidityProvided(msg.sender, liquidityMinted, msg.value, tokenDeposit);
    return tokenDeposit;
}
```

#### g. Withdraw Liquidity
```solidity
function withdraw(uint256 amount) public returns (uint256 ethAmount, uint256 tokenAmount) {
    require(liquidity[msg.sender] >= amount);
    uint256 ethReserve = address(this).balance;
    uint256 tokenReserve = token.balanceOf(address(this));
    
    ethAmount = amount * ethReserve / totalLiquidity;
    tokenAmount = amount * tokenReserve / totalLiquidity;
    
    liquidity[msg.sender] -= amount;
    totalLiquidity -= amount;
    
    (bool sent, ) = payable(msg.sender).call{value: ethAmount}("");
    require(sent);
    require(token.transfer(msg.sender, tokenAmount));
    emit LiquidityRemoved(msg.sender, amount, tokenAmount, ethAmount);
    return (ethAmount, tokenAmount);
}
```

# Over-Collateralized Lending Challenge - DeFi Implementation
## Giới thiệu Project

Project này triển khai một **giao thức cho vay thế chấp vượt mức** (Over-collateralized Lending) trên nền tảng Ethereum sử dụng Solidity. Hệ thống cho phép người dùng thế chấp ETH để vay token CORN với **tỷ lệ an toàn là 120%**.

### Các thành phần chính

1. **Core Lending** (`Lending.sol`): Xử lý nạp/rút tài sản thế chấp, vay/trả nợ và cơ chế thanh lý (Liquidation).

2. **Side Quest 1 - Flash Loan**: Triển khai tính năng cho vay nhanh không cần thế chấp và hợp đồng `FlashLoanLiquidator.sol` để thanh lý vị thế xấu mà không cần vốn tự có.

3. **Side Quest 2 - Leverage**: Triển khai chiến lược đòn bẩy (Looping) thông qua hợp đồng `Leverage.sol`, tự động hóa việc quay vòng vốn để tăng vị thế tài sản.

---

## Yêu cầu hệ thống

* **NodeJS:** >= 16.x
* **Yarn:** v1.x
* **Hardhat/Foundry** (Tùy theo boilerplate bạn sử dụng)

---

## Hướng dẫn chạy từng bước

### Bước 1: Cài đặt môi trường

Mở terminal và thực hiện các lệnh sau:

```bash
# Clone repository về máy
git clone [Link-Github-Cua-Ban]

# Vào thư mục project
cd [Ten-Thu-Muc-Project]

# Cài đặt các thư viện cần thiết
yarn install
```

### Bước 2: Khởi chạy Blockchain nội bộ (Local Node)

Mở một cửa sổ terminal mới và chạy:

```bash
yarn chain
```

### Bước 3: Biên dịch và Triển khai (Deployment)

Quay lại terminal chính để deploy các Smart Contract lên mạng local:

```bash
yarn deploy --reset
```

**Lưu ý:** Script `00_deploy_contracts.ts` sẽ tự động cấu hình các tham số ban đầu cho Lending, DEX và các Side Quests.

### Bước 4: Chạy thử nghiệm Logic (Simulation)

Kiểm tra các kịch bản thực tế (nạp tiền, vay, thay đổi giá, thanh lý):

```bash
yarn simulate
```

### Bước 5: Kiểm tra trên giao diện (Frontend Debug)

Nếu project có tích hợp UI:

1. Chạy UI: `yarn start`
2. Truy cập: `http://localhost:3000`
3. Vào tab **Debug Contracts** để tương tác trực tiếp với các hàm:
   - `addCollateral`: Gửi ETH vào
   - `borrowCorn`: Vay token
   - `liquidate`: Thử nghiệm thanh lý khi giá ETH giảm

---

## Thông số kỹ thuật quan trọng

- **Collateral Ratio:** 120% (Tỷ lệ tài sản / khoản vay)
- **Liquidation Reward:** 10% (Phần thưởng cho người thanh lý)
- **Price Oracle:** Tích hợp từ `CornDEX` để cập nhật giá ETH/CORN thời gian thực

---

## Cấu trúc mã nguồn chính

```
contracts/
├── Lending.sol              # Logic ngân hàng lõi
├── FlashLoanLiquidator.sol  # Hợp đồng thực thi flash loan
└── Leverage.sol             # Hợp đồng thực thi đòn bẩy

deploy/
└── 00_deploy_contracts.ts   # Script deployment
```

---

# MyUSD Stablecoin Challenge - Speed Run Ethereum
## Mục tiêu Challenge

Xây dựng một hệ thống **stablecoin phi tập trung** (MyUSD) được thế chấp bởi ETH, với các tính năng:
-  Quản lý collateral (ETH)
-  Mint/Burn stablecoin
-  Hệ thống lãi suất động
-  Liquidation mechanism
-  Duy trì peg ở mức $1 USD

**Challenge Link**: https://speedrunethereum.com/challenge/stablecoins

---

## Cấu trúc Project

```
challenge-stablecoins/
├── packages/
│   ├── hardhat/
│   │   ├── contracts/
│   │   │   ├── MyUSDEngine.sol      ← Contract chính (đã implement)
│   │   │   ├── MyUSD.sol
│   │   │   ├── Oracle.sol
│   │   │   ├── MyUSDStaking.sol
│   │   │   ├── DEX.sol
│   │   │   └── RateController.sol
│   │   ├── deploy/
│   │   └── test/
│   └── nextjs/
│       ├── app/
│       └── components/
├── README.md                         ← File này
└── package.json
```

---

## Yêu cầu hệ thống

### Phần mềm cần cài đặt:

1. **Node.js** (>= v20.18.3)
   ```bash
   node --version  # Kiểm tra version
   ```
   Download tại: https://nodejs.org/

2. **Yarn** (v1 hoặc v2+)
   ```bash
   npm install -g yarn
   yarn --version  # Kiểm tra version
   ```

3. **Git**
   ```bash
   git --version
   ```
   Download tại: https://git-scm.com/

4. **Metamask** hoặc ví crypto tương tự
   - Extension cho Chrome/Firefox: https://metamask.io/

---

## Bước 1: Clone và Cài đặt

### 1.1. Tạo project từ template

```bash
npx create-eth@1.0.2 -e scaffold-eth/se-2-challenges:challenge-stablecoins challenge-stablecoins
```

### 1.2. Di chuyển vào thư mục project

```bash
cd challenge-stablecoins
```

### 1.3. Cài đặt dependencies

```bash
yarn install
```

**Lưu ý**: Quá trình này có thể mất 5-10 phút

---

## Bước 2: Chạy Local Development

### 2.1. Terminal 1 - Khởi động Local Blockchain

```bash
yarn chain
```

**Kết quả mong đợi**:
```
Started HTTP and WebSocket JSON-RPC server at http://127.0.0.1:8545/
```

**Để terminal này chạy, không tắt!**

### 2.2. Terminal 2 - Deploy Contracts

Mở terminal mới:

```bash
yarn deploy
```

**Kết quả mong đợi**:
```
deploying "DEX" (tx: 0x...)
deploying "MyUSD" (tx: 0x...)
deploying "MyUSDEngine" (tx: 0x...)
deploying "MyUSDStaking" (tx: 0x...)
deploying "Oracle" (tx: 0x...)
deploying "RateController" (tx: 0x...)
```

### 2.3. Terminal 3 - Khởi động Frontend

Mở terminal thứ 3:

```bash
yarn start
```

**Kết quả mong đợi**:
```
ready - started server on 0.0.0.0:3000, url: http://localhost:3000
```

### 2.4. Truy cập ứng dụng

Mở trình duyệt và truy cập:
```
http://localhost:3000
```

---

## Bước 3: Implement MyUSDEngine.sol

### 3.1. Các functions đã implement:

####  Checkpoint 2: Depositing Collateral
- `addCollateral()` - Nạp ETH làm collateral
- `calculateCollateralValue()` - Tính giá trị USD của collateral

####  Checkpoint 3: Interest System  
- `_getCurrentExchangeRate()` - Tính exchange rate với lãi
- `_accrueInterest()` - Cập nhật lãi suất tích lũy
- `_getMyUSDToShares()` - Convert MyUSD sang shares

####  Checkpoint 4: Minting MyUSD
- `getCurrentDebtValue()` - Tính debt bao gồm lãi
- `calculatePositionRatio()` - Tính tỷ lệ thế chấp
- `_validatePosition()` - Validate vị thế an toàn
- `mintMyUSD()` - Mint MyUSD token

####  Checkpoint 5: Borrow Rates
- `setBorrowRate()` - Cập nhật lãi suất vay

####  Checkpoint 6: Repaying & Withdrawing
- `repayUpTo()` - Trả nợ
- `withdrawCollateral()` - Rút collateral

####  Checkpoint 7: Liquidation
- `isLiquidatable()` - Kiểm tra có thể thanh lý
- `liquidate()` - Thanh lý vị thế không an toàn

### 3.3. Re-deploy sau khi update

```bash
yarn deploy --reset
```

---

## Bước 4: Testing trên Local

### 4.1. Test Deposit Collateral

1. Truy cập http://localhost:3000
2. Click vào biểu tượng **Collateral** (icon đầu tiên bên phải)
3. Nhập số lượng ETH (ví dụ: 1 ETH)
4. Click **Add Collateral**
5. Confirm transaction trong Metamask

**Kết quả**: Bạn sẽ thấy collateral của mình hiển thị trong bảng bên trái

### 4.2. Test Mint MyUSD

1. Click vào biểu tượng **Mint** (icon giữa)
2. Tính toán số MyUSD tối đa có thể mint:
   ```
   Max MyUSD = (Collateral Value × 100) ÷ 150
   Ví dụ: 1 ETH × $2000 = $2000
   Max MyUSD = $2000 × 100 ÷ 150 = $1333.33
   ```
3. Nhập số lượng MyUSD (không vượt quá max)
4. Click **Mint MyUSD**
5. Confirm transaction

**Kết quả**: 
- MyUSD balance tăng
- Position Ratio hiển thị (>= 150%)

### 4.3. Test Interest Rate

1. Tìm phần **Rate Controls**
2. Click icon **Edit** bên cạnh Borrow Rate
3. Nhập rate mới (ví dụ: 500 = 5%)
4. Click **Update**

**Kết quả**: Borrow Rate được cập nhật

### 4.4. Test Repay Debt

1. Click vào biểu tượng **Repay**
2. Nhập số lượng MyUSD muốn trả
3. Click **Repay**
4. Confirm transaction

**Kết quả**: Debt giảm, Position Ratio tăng

### 4.5. Test Withdraw Collateral

1. Click vào biểu tượng **Withdraw** (collateral menu)
2. Nhập số lượng ETH muốn rút
3. Click **Withdraw**

**Lưu ý**: Không thể rút nếu làm Position Ratio < 150%

### 4.6. Test Liquidation

**Tạo vị thế có thể liquidate**:

1. Đặt Borrow Rate = 1000% (10%)
2. Mint maximum MyUSD
3. Đợi một chút để interest accrual làm Position Ratio < 150%

**Liquidate bằng account khác**:

1. Mở Private/Incognito browser tab
2. Truy cập http://localhost:3000
3. Click **Faucet** để lấy ETH
4. Swap ETH → MyUSD (đủ để trả debt)
5. Approve MyUSD cho Engine contract
6. Click **Liquidate** trên vị thế unsafe

**Kết quả**: 
- Liquidator nhận collateral + 10% bonus
- Vị thế bị liquidate được clear debt

---

## Bước 5: Deploy lên Testnet (Sepolia)

### 5.1. Chuẩn bị

1. **Tạo deployer wallet**:
   ```bash
   yarn generate
   ```
   
   Lưu lại mnemonic phrase được tạo ra!

2. **Xem địa chỉ deployer**:
   ```bash
   yarn account
   ```

3. **Lấy Sepolia ETH từ faucet**:
   - https://sepoliafaucet.com/
   - https://www.alchemy.com/faucets/ethereum-sepolia
   - Gửi ít nhất 0.5 ETH vào địa chỉ deployer

### 5.2. Cấu hình network

**File**: `packages/hardhat/hardhat.config.ts`

Tìm và sửa dòng:
```typescript
const defaultNetwork = "localhost";
```

Thành:
```typescript
const defaultNetwork = "sepolia";
```

### 5.3. Deploy contracts

```bash
yarn deploy --network sepolia
```

**Kết quả mong đợi**:
```
deploying "DEX" (tx: 0x...)...deployed at 0x... 
deploying "MyUSD" (tx: 0x...)...deployed at 0x...
deploying "MyUSDEngine" (tx: 0x...)...deployed at 0x...
...
```

**Lưu lại địa chỉ MyUSDEngine!**

### 5.4. Verify contracts

```bash
yarn verify --network sepolia
```

**Kết quả**:
```
 DEX - verified
 MyUSD - verified  
 MyUSDEngine - verified
 MyUSDStaking - verified
 Oracle - verified
 RateController - verified
```

---

## Bước 6: Deploy Frontend

### 6.1. Cấu hình frontend

**File**: `packages/nextjs/scaffold.config.ts`

Tìm và sửa:
```typescript
targetNetworks: [chains.hardhat],
```

Thành:
```typescript
targetNetworks: [chains.sepolia],
```

### 6.2. Build và deploy lên Vercel

1. **Login Vercel**:
   ```bash
   yarn vercel:login
   ```

2. **Deploy**:
   ```bash
   yarn vercel
   ```

3. **Làm theo hướng dẫn**:
   - Set up and deploy? Yes
   - Which scope? (chọn account của bạn)
   - Link to existing project? No
   - Project name? (enter hoặc để default)
   - Directory? ./packages/nextjs
   - Override settings? No

4. **Kết quả**:
   ```
    Production: https://your-app-xxxx.vercel.app
   ```

### 6.3. Deploy production URL

Để deploy lên URL production cố định:

```bash
yarn vercel --prod
```

---

## Bước 7: Chạy Simulations (Optional)

### 7.1. Market Simulation

Mô phỏng các market participants:

```bash
yarn simulate
```

**Quan sát**:
- Bots deposit collateral
- Bots mint MyUSD
- MyUSD price dao động
- Total supply thay đổi

### 7.2. Interest Rate Controller

Tự động điều chỉnh rates để duy trì peg:

```bash
yarn interest-rate-controller
```

**Quan sát**:
- Borrow rate tự động thay đổi
- Savings rate được điều chỉnh
- MyUSD price ổn định gần $1

---

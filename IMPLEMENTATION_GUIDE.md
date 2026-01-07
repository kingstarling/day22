# Uniswap V2 部署项目 - 详细实施指南

## 📋 总览

本指南将带你一步步完成 Uniswap V2 的本地部署，包括：
- ✅ 创建 Foundry 项目
- ✅ 添加并修改 Uniswap V2 合约
- ✅ 删除 SafeMath（0.8+ 不需要）
- ✅ 添加中文注释
- ✅ 解决 init_code_hash 问题
- ✅ 完整测试

**预计时间**: 2-3 小时

---

## Step 1: 创建项目

```bash
cd /Users/wangrenchang/Desktop/ETHChingMai

# 创建项目目录
mkdir -p day22/day22P1 && cd day22/day22P1

# 初始化 Foundry 项目
forge init --no-git .

# 初始化 Git
git init

# 创建目录结构
mkdir -p src/core
mkdir -p src/periphery/libraries
mkdir -p src/test
mkdir -p src/interfaces
```

---

## Step 2: 获取 Uniswap V2 源码

### 方式 1: 从 GitHub 下载（推荐）

```bash
# 下载 Core 合约
curl -L https://github.com/Uniswap/v2-core/archive/refs/heads/master.zip -o v2-core.zip
unzip v2-core.zip
cp -r v2-core-master/contracts/* src/core/
rm -rf v2-core-master v2-core.zip

# 下载 Periphery 合约
curl -L https://github.com/Uniswap/v2-periphery/archive/refs/heads/master.zip -o v2-periphery.zip
unzip v2-periphery.zip
cp -r v2-periphery-master/contracts/* src/periphery/
rm -rf v2-periphery-master v2-periphery.zip
```

### 方式 2: 手动复制

访问以下链接并手动复制文件：

**Core** (https://github.com/Uniswap/v2-core/tree/master/contracts):
- `UniswapV2Factory.sol`
- `UniswapV2Pair.sol`
- `UniswapV2ERC20.sol`
- `interfaces/*`

**Periphery** (https://github.com/Uniswap/v2-periphery/tree/master/contracts):
- `UniswapV2Router02.sol`
- `libraries/UniswapV2Library.sol`
- `libraries/SafeMath.sol`
- `interfaces/*`

---

## Step 3: 修改 Solidity 版本并删除 SafeMath

### 3.1 创建查找替换脚本

创建 `scripts/upgrade_solidity.sh`:

```bash
#!/bin/bash

# 修改 pragma 版本
find src -name "*.sol" -type f -exec sed -i '' 's/pragma solidity =0\.[56]\.[0-9]*;/pragma solidity ^0.8.20;/g' {} +
find src -name "*.sol" -type f -exec sed -i '' 's/pragma solidity >=0\.[56]\.[0-9]* <0\.[78]\.[0-9]*;/pragma solidity ^0.8.20;/g' {} +

# 删除 SafeMath import
find src -name "*.sol" -type f -exec sed -i '' '/import.*SafeMath/d' {} +

# 删除 using SafeMath
find src -name "*.sol" -type f -exec sed -i '' '/using SafeMath for uint/d' {} +

echo "Solidity version upgraded to 0.8.20"
echo "SafeMath imports removed"
echo "Please manually replace .add/.sub/.mul/.div with +/-/*/÷"
```

运行:
```bash
chmod +x scripts/upgrade_solidity.sh
./scripts/upgrade_solidity.sh
```

### 3.2 手动替换运算符

⚠️ **重要**: 必须手动检查并替换，自动替换可能出错！

#### UniswapV2Pair.sol 修改示例

**查找这些模式并替换**:

```solidity
// 修改前
balance0.sub(_reserve0)
// 修改后
balance0 - _reserve0

// 修改前  
amount0.mul(amount1)
// 修改后
amount0 * amount1

// 修改前
liquidity.sub(MINIMUM_LIQUIDITY)
// 修改后  
liquidity - MINIMUM_LIQUIDITY
```

**完整示例 - `mint()` 函数**:

修改前:
```solidity
function mint(address to) external lock returns (uint liquidity) {
    (uint112 _reserve0, uint112 _reserve1,) = getReserves();
    uint balance0 = IERC20(token0).balanceOf(address(this));
    uint balance1 = IERC20(token1).balanceOf(address(this));
    uint amount0 = balance0.sub(_reserve0);  // ← 修改
    uint amount1 = balance1.sub(_reserve1);  // ← 修改

    bool feeOn = _mintFee(_reserve0, _reserve1);
    uint _totalSupply = totalSupply;
    if (_totalSupply == 0) {
        liquidity = Math.sqrt(amount0.mul(amount1)).sub(MINIMUM_LIQUIDITY);  // ← 修改
        _mint(address(0), MINIMUM_LIQUIDITY);
    } else {
        liquidity = Math.min(amount0.mul(_totalSupply) / _reserve0, amount1.mul(_totalSupply) / _reserve1);  // ← 修改
    }
    require(liquidity > 0, 'UniswapV2: INSUFFICIENT_LIQUIDITY_MINTED');
    _mint(to, liquidity);
}
```

修改后:
```solidity
function mint(address to) external lock returns (uint liquidity) {
    (uint112 _reserve0, uint112 _reserve1,) = getReserves();
    uint balance0 = IERC20(token0).balanceOf(address(this));
    uint balance1 = IERC20(token1).balanceOf(address(this));
    uint amount0 = balance0 - _reserve0;  // ✓
    uint amount1 = balance1 - _reserve1;  // ✓

    bool feeOn = _mintFee(_reserve0, _reserve1);
    uint _totalSupply = totalSupply;
    if (_totalSupply == 0) {
        liquidity = Math.sqrt(amount0 * amount1) - MINIMUM_LIQUIDITY;  // ✓
        _mint(address(0), MINIMUM_LIQUIDITY);
    } else {
        liquidity = Math.min(amount0 * _totalSupply / _reserve0, amount1 * _totalSupply / _reserve1);  // ✓
    }
    require(liquidity > 0, 'UniswapV2: INSUFFICIENT_LIQUIDITY_MINTED');
    _mint(to, liquidity);
}
```

#### UniswapV2Library.sol 修改示例

修改前:
```solidity
function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut)
    internal pure returns (uint amountOut)
{
    require(amountIn > 0, 'UniswapV2Library: INSUFFICIENT_INPUT_AMOUNT');
    require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
    uint amountInWithFee = amountIn.mul(997);  // ← 修改
    uint numerator = amountInWithFee.mul(reserveOut);  // ← 修改
    uint denominator = reserveIn.mul(1000).add(amountInWithFee);  // ← 修改
    amountOut = numerator / denominator;
}
```

修改后:
```solidity
function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut)
    internal pure returns (uint amountOut)
{
    require(amountIn > 0, 'UniswapV2Library: INSUFFICIENT_INPUT_AMOUNT');
    require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
    uint amountInWithFee = amountIn * 997;  // ✓
    uint numerator = amountInWithFee * reserveOut;  // ✓
    uint denominator = reserveIn * 1000 + amountInWithFee;  // ✓
    amountOut = numerator / denominator;
}
```

### 3.3 修改检查清单

需要手动检查并修改的文件：

- [ ] `src/core/UniswapV2Pair.sol` (~20 处修改)
- [ ] `src/core/UniswapV2ERC20.sol` (~5 处修改)
- [ ] `src/periphery/UniswapV2Router02.sol` (~30 处修改)
- [ ] `src/periphery/libraries/UniswapV2Library.sol` (~15 处修改)

**查找命令**:
```bash
# 找到所有需要替换的地方
grep -n "\.add\|\.sub\|\.mul\|\.div" src/core/*.sol src/periphery/**/*.sol
```

---

## Step 4: 添加中文注释

### 4.1 UniswapV2Factory.sol

在文件顶部添加:

```solidity
/**
 * @title UniswapV2Factory
 * @author Uniswap
 * @notice Uniswap V2 工厂合约 - 负责创建和管理所有交易对
 * 
 * 核心功能：
 * - createPair: 为两个代币创建新的交易对合约
 * - getPair: 查询两个代币的交易对地址
 * - allPairs: 返回所有已创建的交易对列表
 * - feeTo/feeToSetter: 管理协议费用接收地址
 * 
 * 设计特点：
 * - 使用 CREATE2 创建确定性地址
 * - 每对代币只能有一个交易对
 * - 任何人都可以创建交易对
 */
pragma solidity ^0.8.20;

contract UniswapV2Factory is IUniswapV2Factory {
    
    // 协议费用接收地址（如果开启）
    address public feeTo;
    
    // 有权设置 feeTo 的地址
    address public feeToSetter;
    
    // 存储交易对映射：token0 => token1 => pair 地址
    // 注意：getPair[tokenA][tokenB] 和 getPair[tokenB][tokenA] 返回相同地址
    mapping(address => mapping(address => address)) public getPair;
    
    // 所有交易对地址数组
    address[] public allPairs;
    
    /**
     * @notice 创建新的交易对
     * @dev 使用 CREATE2 部署，确保地址可预测
     * @param tokenA 代币 A 的地址
     * @param tokenB 代币 B 的地址
     * @return pair 新创建的交易对地址
     */
    function createPair(address tokenA, address tokenB) 
        external 
        returns (address pair) 
    {
        // 确保两个代币地址不同
        require(tokenA != tokenB, 'UniswapV2: IDENTICAL_ADDRESSES');
        
        // 按地址大小排序，确保 token0 < token1
        (address token0, address token1) = tokenA < tokenB ? (tokenA, tokenB) : (tokenB, tokenA);
        
        // 确保 token0 不是零地址
        require(token0 != address(0), 'UniswapV2: ZERO_ADDRESS');
        
        // 确保该交易对尚未创建
        require(getPair[token0][token1] == address(0), 'UniswapV2: PAIR_EXISTS');
        
        // 获取 UniswapV2Pair 合约的 bytecode
        bytes memory bytecode = type(UniswapV2Pair).creationCode;
        
        // 使用两个代币地址生成 salt
        bytes32 salt = keccak256(abi.encodePacked(token0, token1));
        
        // 使用 CREATE2 部署合约
        assembly {
            pair := create2(0, add(bytecode, 32), mload(bytecode), salt)
        }
        
        // 初始化交易对
        IUniswapV2Pair(pair).initialize(token0, token1);
        
        // 双向存储映射
        getPair[token0][token1] = pair;
        getPair[token1][token0] = pair;
        
        // 添加到数组
        allPairs.push(pair);
        
        // 触发事件
        emit PairCreated(token0, token1, pair, allPairs.length);
    }
}
```

### 4.2 其他合约注释模板

创建 `docs/CONTRACT_COMMENTS.md` 记录所有注释：

```markdown
# 合约注释指南

## UniswapV2Pair.sol

### 主要功能
- mint(): 添加流动性
- burn(): 移除流动性  
- swap(): 代币交换
- skim(): 强制平衡储备
- sync(): 同步储备

## UniswapV2Router02.sol

### 主要功能
- addLiquidity(): 添加流动性（ERC20-ERC20）
- removeLiquidity(): 移除流动性
- swapExactTokensForTokens(): 精确输入交换
- swapTokensForExactTokens(): 精确输出交换
```

---

## Step 5: 创建部署脚本

### 5.1 部署 Core 合约

`script/01_DeployCore.s.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {UniswapV2Factory} from "../src/core/UniswapV2Factory.sol";

/**
 * @title DeployCore
 * @notice 部署 Uniswap V2 核心合约（Factory）
 * 
 * 使用方法:
 * forge script script/01_DeployCore.s.sol --rpc-url $RPC_URL --broadcast
 */
contract DeployCore is Script {
    
    function run() external returns (UniswapV2Factory factory) {
        // 从环境变量获取私钥
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Deployer address:", deployer);
        console.log("Deployer balance:", deployer.balance);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // 部署 Factory，deployer 作为 feeToSetter
        factory = new UniswapV2Factory(deployer);
        
        console.log("\n=== Deployment Summary ===");
        console.log("UniswapV2Factory:", address(factory));
        console.log("FeeToSetter:", factory.feeToSetter());
        console.log("Pairs Count:", factory.allPairsLength());
        
        vm.stopBroadcast();
        
        // 保存地址到文件
        vm.writeFile(
            "deployments/core.txt",
            string(abi.encodePacked("FACTORY=", vm.toString(address(factory))))
        );
        
        return factory;
    }
}
```

### 5.2 计算 init_code_hash

`script/02_CalculateHash.s.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {UniswapV2Pair} from "../src/core/UniswapV2Pair.sol";

/**
 * @title CalculateHash
 * @notice 计算 UniswapV2Pair 的 init code hash
 * 
 * 这个 hash 用于 UniswapV2Library.pairFor() 函数中
 * CREATE2 地址计算需要这个值
 * 
 * 使用方法:
 * forge script script/02_CalculateHash.s.sol
 */
contract CalculateHash is Script {
    
    function run() external view {
        // 获取 Pair 合约的 creation code
        bytes memory bytecode = type(UniswapV2Pair).creationCode;
        
        // 计算 keccak256 hash
        bytes32 hash = keccak256(bytecode);
        
        console.log("\n=== UniswapV2Pair Init Code Hash ===\n");
        console.log("Bytecode length:", bytecode.length);
        console.logBytes32(hash);
        
        console.log("\n=== Copy to UniswapV2Library.sol ===\n");
        console.log("Replace the init code hash in pairFor() function:");
        console.log("hex'%s'", vm.toString(abi.encodePacked(hash)));
        
        console.log("\n=== Full pairFor() snippet ===\n");
        console.log("pair = address(uint160(uint256(keccak256(abi.encodePacked(");
        console.log("    hex'ff',");
        console.log("    factory,");
        console.log("    keccak256(abi.encodePacked(token0, token1)),");
        console.log("    hex'%s' // init code hash", vm.toString(abi.encodePacked(hash)));
        console.log(")))));");
    }
}
```

### 5.3 部署 Periphery

`script/03_DeployPeriphery.s.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {UniswapV2Router02} from "../src/periphery/UniswapV2Router02.sol";
import {WETH9} from "../src/test/WETH9.sol";

/**
 * @title DeployPeriphery
 * @notice 部署 Uniswap V2 周边合约（Router + WETH）
 * 
 * 前提条件:
 * 1. Factory 已部署
 * 2. UniswapV2Library.sol 中的 init code hash 已更新
 * 
 * 使用方法:
 * export FACTORY_ADDRESS=0x...
 * forge script script/03_DeployPeriphery.s.sol --rpc-url $RPC_URL --broadcast
 */
contract DeployPeriphery is Script {
    
    function run() external {
        // 从环境变量获取 Factory 地址
        address factory = vm.envAddress("FACTORY_ADDRESS");
        require(factory != address(0), "FACTORY_ADDRESS not set");
        
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);
        
        // 部署 WETH (Wrapped ETH)
        WETH9 weth = new WETH9();
        console.log("WETH deployed at:", address(weth));
        
        // 部署 Router
        UniswapV2Router02 router = new UniswapV2Router02(factory, address(weth));
        console.log("UniswapV2Router02 deployed at:", address(router));
        
        console.log("\n=== Deployment Summary ===");
        console.log("Factory:", factory);
        console.log("WETH:", address(weth));
        console.log("Router:", address(router));
        
        vm.stopBroadcast();
        
        // 保存地址
        string memory addresses = string(abi.encodePacked(
            "FACTORY=", vm.toString(factory), "\n",
            "WETH=", vm.toString(address(weth)), "\n",
            "ROUTER=", vm.toString(address(router))
        ));
        vm.writeFile("deployments/periphery.txt", addresses);
    }
}
```

---

## Step 6: 完整部署流程

### 6.1 准备测试代币

创建 `src/test/WETH9.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract WETH9 {
    string public name     = "Wrapped Ether";
    string public symbol   = "WETH";
    uint8  public decimals = 18;

    event  Approval(address indexed src, address indexed guy, uint wad);
    event  Transfer(address indexed src, address indexed dst, uint wad);
    event  Deposit(address indexed dst, uint wad);
    event  Withdrawal(address indexed src, uint wad);

    mapping (address => uint)                       public  balanceOf;
    mapping (address => mapping (address => uint))  public  allowance;

    receive() external payable {
        deposit();
    }
    
    function deposit() public payable {
        balanceOf[msg.sender] += msg.value;
        emit Deposit(msg.sender, msg.value);
    }
    
    function withdraw(uint wad) public {
        require(balanceOf[msg.sender] >= wad);
        balanceOf[msg.sender] -= wad;
        payable(msg.sender).transfer(wad);
        emit Withdrawal(msg.sender, wad);
    }

    function totalSupply() public view returns (uint) {
        return address(this).balance;
    }

    function approve(address guy, uint wad) public returns (bool) {
        allowance[msg.sender][guy] = wad;
        emit Approval(msg.sender, guy, wad);
        return true;
    }

    function transfer(address dst, uint wad) public returns (bool) {
        return transferFrom(msg.sender, dst, wad);
    }

    function transferFrom(address src, address dst, uint wad)
        public
        returns (bool)
    {
        require(balanceOf[src] >= wad);

        if (src != msg.sender && allowance[src][msg.sender] != type(uint).max) {
            require(allowance[src][msg.sender] >= wad);
            allowance[src][msg.sender] -= wad;
        }

        balanceOf[src] -= wad;
        balanceOf[dst] += wad;

        emit Transfer(src, dst, wad);

        return true;
    }
}
```

### 6.2 执行部署

```bash
# 1. 编译
forge build

# 如果编译失败，检查错误并修复

# 2. 计算 init_code_hash
forge script script/02_CalculateHash.s.sol

# 3. 复制输出的 hash

# 4. 打开 src/periphery/libraries/UniswapV2Library.sol
# 找到 pairFor 函数，替换 init code hash

# 5. 重新编译
forge build

# 6. 部署 Core
forge script script/01_DeployCore.s.sol --rpc-url anvil --broadcast

# 7. 记录 Factory 地址
export FACTORY_ADDRESS=$(grep FACTORY deployments/core.txt | cut -d= -f2)

# 8. 部署 Periphery
forge script script/03_DeployPeriphery.s.sol --rpc-url anvil --broadcast
```

---

## Step 7: 测试验证

创建 `test/UniswapV2.t.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {UniswapV2Factory} from "../src/core/UniswapV2Factory.sol";
import {UniswapV2Pair} from "../src/core/UniswapV2Pair.sol";
import {UniswapV2Router02} from "../src/periphery/UniswapV2Router02.sol";
import {WETH9} from "../src/test/WETH9.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

// 简单的测试代币
contract TestToken is ERC20 {
    constructor(string memory name, string memory symbol) ERC20(name, symbol) {
        _mint(msg.sender, 1000000 ether);
    }
}

contract UniswapV2Test is Test {
    UniswapV2Factory factory;
    UniswapV2Router02 router;
    WETH9 weth;
    TestToken tokenA;
    TestToken tokenB;
    
    address user = makeAddr("user");
    
    function setUp() public {
        // 部署合约
        factory = new UniswapV2Factory(address(this));
        weth = new WETH9();
        router = new UniswapV2Router02(address(factory), address(weth));
        
        // 创建测试代币
        tokenA = new TestToken("Token A", "TKA");
        tokenB = new TestToken("Token B", "TKB");
        
        // 给 user 发送代币
        tokenA.transfer(user, 10000 ether);
        tokenB.transfer(user, 10000 ether);
    }
    
    function testCreatePair() public {
        address pair = factory.createPair(address(tokenA), address(tokenB));
        
        assertTrue(pair != address(0));
        assertEq(factory.allPairsLength(), 1);
        assertEq(factory.getPair(address(tokenA), address(tokenB)), pair);
    }
    
    function testAddLiquidity() public {
        vm.startPrank(user);
        
        // Approve
        tokenA.approve(address(router), 100 ether);
        tokenB.approve(address(router), 100 ether);
        
        // Add liquidity
        (uint amountA, uint amountB, uint liquidity) = router.addLiquidity(
            address(tokenA),
            address(tokenB),
            100 ether,
            100 ether,
            0,
            0,
            user,
            block.timestamp + 1 hours
        );
        
        assertEq(amountA, 100 ether);
        assertEq(amountB, 100 ether);
        assertTrue(liquidity > 0);
        
        // 验证 pair 创建
        address pair = factory.getPair(address(tokenA), address(tokenB));
        assertTrue(pair != address(0));
        
        vm.stopPrank();
    }
    
    function testSwap() public {
        // 先添加流动性
        tokenA.approve(address(router), 1000 ether);
        tokenB.approve(address(router), 1000 ether);
        
        router.addLiquidity(
            address(tokenA),
            address(tokenB),
            1000 ether,
            1000 ether,
            0,
            0,
            address(this),
            block.timestamp + 1 hours
        );
        
        // User swap
        vm.startPrank(user);
        
        tokenA.approve(address(router), 10 ether);
        
        address[] memory path = new address[](2);
        path[0] = address(tokenA);
        path[1] = address(tokenB);
        
        uint[] memory amounts = router.swapExactTokensForTokens(
            10 ether,
            0,
            path,
            user,
            block.timestamp + 1 hours
        );
        
        assertTrue(amounts[0] == 10 ether);
        assertTrue(amounts[1] > 0);
        
        vm.stopPrank();
    }
}
```

运行测试:
```bash
forge test -vvv
```

---

## 常见问题

### Q1: 编译错误 "Identifier not found"

**A**: 可能缺少 interface 文件，需要从 Uniswap repo 复制所有 interfaces。

### Q2: init_code_hash 不匹配

**A**: 重新运行 `script/02_CalculateHash.s.sol` 并更新 UniswapV2Library.sol。

### Q3: 部署时 gas 不足

**A**: 确保账户有足够 ETH，或使用 `--gas-limit` 参数。

---

## 完成检查清单

- [ ] 项目创建成功
- [ ] Uniswap V2 源码已添加
- [ ] Solidity 版本升级到 0.8.20
- [ ] SafeMath 已删除
- [ ] 运算符已全部替换
- [ ] 中文注释已添加
- [ ] 部署脚本已创建
- [ ] init_code_hash 已计算并更新
- [ ] forge build 成功
- [ ] forge test 通过
- [ ] 本地部署成功

---

完成后，你将拥有一个完整的 Uniswap V2 本地部署项目！

# UniswapV2Library.sol 修改指南

## 文件位置
`src/periphery/libraries/UniswapV2Library.sol`

## 需要修改的内容

### 1. 修改 Solidity 版本

**第 1 行**:
```solidity
// 修改前
pragma solidity >=0.5.0;

// 修改后
pragma solidity ^0.8.20;
```

### 2. SafeMath 替换清单

这个文件中有 **7 处** SafeMath 调用需要替换：

| 行号 | 函数 | 原代码 | 修改后 |
|------|------|--------|--------|
| 37 | quote() | `amountA.mul(reserveB)` | `amountA * reserveB` |
| 44 | getAmountOut() | `amountIn.mul(997)` | `amountIn * 997` |
| 45 | getAmountOut() | `amountInWithFee.mul(reserveOut)` | `amountInWithFee * reserveOut` |
| 46 | getAmountOut() | `reserveIn.mul(1000).add(...)` | `reserveIn * 1000 + ...` |
| 54 | getAmountIn() | `reserveIn.mul(amountOut).mul(1000)` | `reserveIn * amountOut * 1000` |
| 55 | getAmountIn() | `reserveOut.sub(amountOut).mul(997)` | `(reserveOut - amountOut) * 997` |
| 56 | getAmountIn() | `(numerator / denominator).add(1)` | `(numerator / denominator) + 1` |

---

## 详细修改示例

### 函数 1: quote()

**修改前** (第 34-38 行):
```solidity
function quote(uint amountA, uint reserveA, uint reserveB) internal pure returns (uint amountB) {
    require(amountA > 0, 'UniswapV2Library: INSUFFICIENT_AMOUNT');
    require(reserveA > 0 && reserveB > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
    amountB = amountA.mul(reserveB) / reserveA;  // ← 修改这行
}
```

**修改后**:
```solidity
function quote(uint amountA, uint reserveA, uint reserveB) internal pure returns (uint amountB) {
    require(amountA > 0, 'UniswapV2Library: INSUFFICIENT_AMOUNT');
    require(reserveA > 0 && reserveB > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
    amountB = amountA * reserveB / reserveA;  // ✓
}
```

---

### 函数 2: getAmountOut()

**修改前** (第 41-48 行):
```solidity
function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut) internal pure returns (uint amountOut) {
    require(amountIn > 0, 'UniswapV2Library: INSUFFICIENT_INPUT_AMOUNT');
    require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
    uint amountInWithFee = amountIn.mul(997);  // ← 修改
    uint numerator = amountInWithFee.mul(reserveOut);  // ← 修改
    uint denominator = reserveIn.mul(1000).add(amountInWithFee);  // ← 修改
    amountOut = numerator / denominator;
}
```

**修改后**:
```solidity
function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut) internal pure returns (uint amountOut) {
    require(amountIn > 0, 'UniswapV2Library: INSUFFICIENT_INPUT_AMOUNT');
    require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
    uint amountInWithFee = amountIn * 997;  // ✓
    uint numerator = amountInWithFee * reserveOut;  // ✓
    uint denominator = reserveIn * 1000 + amountInWithFee;  // ✓
    amountOut = numerator / denominator;
}
```

---

### 函数 3: getAmountIn()

**修改前** (第 51-57 行):
```solidity
function getAmountIn(uint amountOut, uint reserveIn, uint reserveOut) internal pure returns (uint amountIn) {
    require(amountOut > 0, 'UniswapV2Library: INSUFFICIENT_OUTPUT_AMOUNT');
    require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
    uint numerator = reserveIn.mul(amountOut).mul(1000);  // ← 修改
    uint denominator = reserveOut.sub(amountOut).mul(997);  // ← 修改
    amountIn = (numerator / denominator).add(1);  // ← 修改
}
```

**修改后**:
```solidity
function getAmountIn(uint amountOut, uint reserveIn, uint reserveOut) internal pure returns (uint amountIn) {
    require(amountOut > 0, 'UniswapV2Library: INSUFFICIENT_OUTPUT_AMOUNT');
    require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
    uint numerator = reserveIn * amountOut * 1000;  // ✓
    uint denominator = (reserveOut - amountOut) * 997;  // ✓ 注意括号
    amountIn = (numerator / denominator) + 1;  // ✓
}
```

**注意**: 第 55 行需要加括号！  
`reserveOut.sub(amountOut)` → `(reserveOut - amountOut)`

---

## 完整修改后的文件

```solidity
pragma solidity ^0.8.20;

import '@uniswap/v2-core/contracts/interfaces/IUniswapV2Pair.sol';

library UniswapV2Library {

    // returns sorted token addresses, used to handle return values from pairs sorted in this order
    function sortTokens(address tokenA, address tokenB) internal pure returns (address token0, address token1) {
        require(tokenA != tokenB, 'UniswapV2Library: IDENTICAL_ADDRESSES');
        (token0, token1) = tokenA < tokenB ? (tokenA, tokenB) : (tokenB, tokenA);
        require(token0 != address(0), 'UniswapV2Library: ZERO_ADDRESS');
    }

    // calculates the CREATE2 address for a pair without making any external calls
    function pairFor(address factory, address tokenA, address tokenB) internal pure returns (address pair) {
        (address token0, address token1) = sortTokens(tokenA, tokenB);
        pair = address(uint160(uint256(keccak256(abi.encodePacked(
                hex'ff',
                factory,
                keccak256(abi.encodePacked(token0, token1)),
                hex'96e8ac4277198ff8b6f785478aa9a39f403cb768dd02cbee326c3e7da348845f' // init code hash
            )))));
    }

    // fetches and sorts the reserves for a pair
    function getReserves(address factory, address tokenA, address tokenB) internal view returns (uint reserveA, uint reserveB) {
        (address token0,) = sortTokens(tokenA, tokenB);
        (uint reserve0, uint reserve1,) = IUniswapV2Pair(pairFor(factory, tokenA, tokenB)).getReserves();
        (reserveA, reserveB) = tokenA == token0 ? (reserve0, reserve1) : (reserve1, reserve0);
    }

    // given some amount of an asset and pair reserves, returns an equivalent amount of the other asset
    function quote(uint amountA, uint reserveA, uint reserveB) internal pure returns (uint amountB) {
        require(amountA > 0, 'UniswapV2Library: INSUFFICIENT_AMOUNT');
        require(reserveA > 0 && reserveB > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
        amountB = amountA * reserveB / reserveA;  // ✓ 修改
    }

    // given an input amount of an asset and pair reserves, returns the maximum output amount of the other asset
    function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut) internal pure returns (uint amountOut) {
        require(amountIn > 0, 'UniswapV2Library: INSUFFICIENT_INPUT_AMOUNT');
        require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
        uint amountInWithFee = amountIn * 997;  // ✓ 修改
        uint numerator = amountInWithFee * reserveOut;  // ✓ 修改
        uint denominator = reserveIn * 1000 + amountInWithFee;  // ✓ 修改
        amountOut = numerator / denominator;
    }

    // given an output amount of an asset and pair reserves, returns a required input amount of the other asset
    function getAmountIn(uint amountOut, uint reserveIn, uint reserveOut) internal pure returns (uint amountIn) {
        require(amountOut > 0, 'UniswapV2Library: INSUFFICIENT_OUTPUT_AMOUNT');
        require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
        uint numerator = reserveIn * amountOut * 1000;  // ✓ 修改
        uint denominator = (reserveOut - amountOut) * 997;  // ✓ 修改（注意括号）
        amountIn = (numerator / denominator) + 1;  // ✓ 修改
    }

    // performs chained getAmountOut calculations on any number of pairs
    function getAmountsOut(address factory, uint amountIn, address[] memory path) internal view returns (uint[] memory amounts) {
        require(path.length >= 2, 'UniswapV2Library: INVALID_PATH');
        amounts = new uint[](path.length);
        amounts[0] = amountIn;
        for (uint i; i < path.length - 1; i++) {
            (uint reserveIn, uint reserveOut) = getReserves(factory, path[i], path[i + 1]);
            amounts[i + 1] = getAmountOut(amounts[i], reserveIn, reserveOut);
        }
    }

    // performs chained getAmountIn calculations on any number of pairs
    function getAmountsIn(address factory, uint amountOut, address[] memory path) internal view returns (uint[] memory amounts) {
        require(path.length >= 2, 'UniswapV2Library: INVALID_PATH');
        amounts = new uint[](path.length);
        amounts[amounts.length - 1] = amountOut;
        for (uint i = path.length - 1; i > 0; i--) {
            (uint reserveIn, uint reserveOut) = getReserves(factory, path[i - 1], path[i]);
            amounts[i - 1] = getAmountIn(amounts[i], reserveIn, reserveOut);
        }
    }
}
```

---

## 重点注意事项

### ⚠️ pairFor() 函数的 Address 转换

**第 18 行也需要修改**:

```solidity
// 修改前 (0.5.x)
pair = address(uint(keccak256(...)));

// 修改后 (0.8.20)
pair = address(uint160(uint256(keccak256(...))));
```

**原因**: Solidity 0.8+ 要求明确类型转换路径：
- `bytes32` (keccak256) → `uint256` → `uint160` → `address`

---

## 修改步骤

1. 打开文件：
```bash
code src/periphery/libraries/UniswapV2Library.sol
```

2. 修改第 1 行 pragma

3. 修改第 18 行 address 转换

4. 修改 7 处 SafeMath 调用

5. 保存并编译：
```bash
forge build
```

---

## 验证

修改完成后运行：

```bash
# 编译验证
forge build

# 如果有错误，检查：
# 1. 括号是否匹配
# 2. address 转换是否正确
# 3. 所有 .mul .add .sub 是否都已替换
```

---

好了！现在你可以打开并修改这个文件了。文件比较小，只需要修改 7-8 处，预计 10 分钟完成！

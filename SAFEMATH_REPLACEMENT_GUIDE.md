# SafeMath 替换完整示例 - UniswapV2Pair.sol

## 文件概览

**文件**: `src/core/UniswapV2Pair.sol`  
**预计修改**: ~20 处 SafeMath 调用  
**预计时间**: 15-20 分钟

---

## 修改前后对照

### 1. 文件头部

#### 修改前
```solidity
pragma solidity =0.6.6;

import './interfaces/IUniswapV2Pair.sol';
import './UniswapV2ERC20.sol';
import './libraries/Math.sol';
import './libraries/UQ112x112.sol';
import './interfaces/IERC20.sol';
import './interfaces/IUniswapV2Factory.sol';
import './interfaces/IUniswapV2Callee.sol';
```

#### 修改后
```solidity
pragma solidity ^0.8.20;

import './interfaces/IUniswapV2Pair.sol';
import './UniswapV2ERC20.sol';
import './libraries/Math.sol';
import './libraries/UQ112x112.sol';
import './interfaces/IERC20.sol';
import './interfaces/IUniswapV2Factory.sol';
import './interfaces/IUniswapV2Callee.sol';
// SafeMath import 已删除
```

---

### 2. 合约声明

#### 修改前
```solidity
contract UniswapV2Pair is IUniswapV2Pair, UniswapV2ERC20 {
    using SafeMath  for uint;
    using UQ112x112 for uint224;
```

#### 修改后
```solidity
contract UniswapV2Pair is IUniswapV2Pair, UniswapV2ERC20 {
    // using SafeMath for uint; ← 删除
    using UQ112x112 for uint224;
```

---

### 3. update() 函数

#### 修改前
```solidity
function update(uint balance0, uint balance1, uint112 _reserve0, uint112 _reserve1) private {
    require(balance0 <= uint112(-1) && balance1 <= uint112(-1), 'UniswapV2: OVERFLOW');
    uint32 blockTimestamp = uint32(block.timestamp % 2**32);
    uint32 timeElapsed = blockTimestamp - blockTimestampLast; // overflow is desired
    if (timeElapsed > 0 && _reserve0 != 0 && _reserve1 != 0) {
        // * never overflows, and + overflow is desired
        price0CumulativeLast += uint(UQ112x112.encode(_reserve1).uqdiv(_reserve0)) * timeElapsed;
        price1CumulativeLast += uint(UQ112x112.encode(_reserve0).uqdiv(_reserve1)) * timeElapsed;
    }
    reserve0 = uint112(balance0);
    reserve1 = uint112(balance1);
    blockTimestampLast = blockTimestamp;
    emit Sync(reserve0, reserve1);
}
```

#### 修改后
```solidity
function update(uint balance0, uint balance1, uint112 _reserve0, uint112 _reserve1) private {
    require(balance0 <= type(uint112).max && balance1 <= type(uint112).max, 'UniswapV2: OVERFLOW');
    uint32 blockTimestamp = uint32(block.timestamp % 2**32);
    uint32 timeElapsed = blockTimestamp - blockTimestampLast; // overflow is desired
    if (timeElapsed > 0 && _reserve0 != 0 && _reserve1 != 0) {
        // * never overflows, and + overflow is desired  
        price0CumulativeLast += uint(UQ112x112.encode(_reserve1).uqdiv(_reserve0)) * timeElapsed;
        price1CumulativeLast += uint(UQ112x112.encode(_reserve0).uqdiv(_reserve1)) * timeElapsed;
    }
    reserve0 = uint112(balance0);
    reserve1 = uint112(balance1);
    blockTimestampLast = blockTimestamp;
    emit Sync(reserve0, reserve1);
}
```

**关键变化**:
- `uint112(-1)` → `type(uint112).max` （Solidity 0.8+ 语法）

---

### 4. mint() 函数 - 最重要的修改

#### 修改前
```solidity
// this low-level function should be called from a contract which performs important safety checks
function mint(address to) external lock returns (uint liquidity) {
    (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // gas savings
    uint balance0 = IERC20(token0).balanceOf(address(this));
    uint balance1 = IERC20(token1).balanceOf(address(this));
    uint amount0 = balance0.sub(_reserve0);  // ← 修改
    uint amount1 = balance1.sub(_reserve1);  // ← 修改

    bool feeOn = _mintFee(_reserve0, _reserve1);
    uint _totalSupply = totalSupply; // gas savings, must be defined here since totalSupply can update in _mintFee
    if (_totalSupply == 0) {
        liquidity = Math.sqrt(amount0.mul(amount1)).sub(MINIMUM_LIQUIDITY);  // ← 修改
        _mint(address(0), MINIMUM_LIQUIDITY); // permanently lock the first MINIMUM_LIQUIDITY tokens
    } else {
        liquidity = Math.min(amount0.mul(_totalSupply) / _reserve0, amount1.mul(_totalSupply) / _reserve1);  // ← 修改
    }
    require(liquidity > 0, 'UniswapV2: INSUFFICIENT_LIQUIDITY_MINTED');
    _mint(to, liquidity);

    _update(balance0, balance1, _reserve0, _reserve1);
    if (feeOn) kLast = uint(reserve0).mul(reserve1); // reserve0 and reserve1 are up-to-date  // ← 修改
    emit Mint(msg.sender, amount0, amount1);
}
```

#### 修改后
```solidity
// this low-level function should be called from a contract which performs important safety checks
function mint(address to) external lock returns (uint liquidity) {
    (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // gas savings
    uint balance0 = IERC20(token0).balanceOf(address(this));
    uint balance1 = IERC20(token1).balanceOf(address(this));
    uint amount0 = balance0 - _reserve0;  // ✓
    uint amount1 = balance1 - _reserve1;  // ✓

    bool feeOn = _mintFee(_reserve0, _reserve1);
    uint _totalSupply = totalSupply; // gas savings, must be defined here since totalSupply can update in _mintFee
    if (_totalSupply == 0) {
        liquidity = Math.sqrt(amount0 * amount1) - MINIMUM_LIQUIDITY;  // ✓
        _mint(address(0), MINIMUM_LIQUIDITY); // permanently lock the first MINIMUM_LIQUIDITY tokens
    } else {
        liquidity = Math.min(amount0 * _totalSupply / _reserve0, amount1 * _totalSupply / _reserve1);  // ✓
    }
    require(liquidity > 0, 'UniswapV2: INSUFFICIENT_LIQUIDITY_MINTED');
    _mint(to, liquidity);

    _update(balance0, balance1, _reserve0, _reserve1);
    if (feeOn) kLast = uint(reserve0) * reserve1; // reserve0 and reserve1 are up-to-date  // ✓
    emit Mint(msg.sender, amount0, amount1);
}
```

**修改说明**:
- `balance0.sub(_reserve0)` → `balance0 - _reserve0`
- `balance1.sub(_reserve1)` → `balance1 - _reserve1`
- `amount0.mul(amount1)` → `amount0 * amount1`
- `.sub(MINIMUM_LIQUIDITY)` → `- MINIMUM_LIQUIDITY`
- `amount0.mul(_totalSupply)` → `amount0 * _totalSupply`
- `uint(reserve0).mul(reserve1)` → `uint(reserve0) * reserve1`

---

### 5. burn() 函数

#### 修改前
```solidity
// this low-level function should be called from a contract which performs important safety checks
function burn(address to) external lock returns (uint amount0, uint amount1) {
    (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // gas savings
    address _token0 = token0;
    address _token1 = token1;
    uint balance0 = IERC20(_token0).balanceOf(address(this));
    uint balance1 = IERC20(_token1).balanceOf(address(this));
    uint liquidity = balanceOf[address(this)];

    bool feeOn = _mintFee(_reserve0, _reserve1);
    uint _totalSupply = totalSupply; // gas savings, must be defined here since totalSupply can update in _mintFee
    amount0 = liquidity.mul(balance0) / _totalSupply; // using balances ensures pro-rata distribution  // ← 修改
    amount1 = liquidity.mul(balance1) / _totalSupply; // using balances ensures pro-rata distribution  // ← 修改
    require(amount0 > 0 && amount1 > 0, 'UniswapV2: INSUFFICIENT_LIQUIDITY_BURNED');
    _burn(address(this), liquidity);
    _safeTransfer(_token0, to, amount0);
    _safeTransfer(_token1, to, amount1);
    balance0 = IERC20(_token0).balanceOf(address(this));
    balance1 = IERC20(_token1).balanceOf(address(this));

    _update(balance0, balance1, _reserve0, _reserve1);
    if (feeOn) kLast = uint(reserve0).mul(reserve1); // reserve0 and reserve1 are up-to-date  // ← 修改
    emit Burn(msg.sender, amount0, amount1, to);
}
```

#### 修改后
```solidity
// this low-level function should be called from a contract which performs important safety checks
function burn(address to) external lock returns (uint amount0, uint amount1) {
    (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // gas savings
    address _token0 = token0;
    address _token1 = token1;
    uint balance0 = IERC20(_token0).balanceOf(address(this));
    uint balance1 = IERC20(_token1).balanceOf(address(this));
    uint liquidity = balanceOf[address(this)];

    bool feeOn = _mintFee(_reserve0, _reserve1);
    uint _totalSupply = totalSupply; // gas savings, must be defined here since totalSupply can update in _mintFee
    amount0 = liquidity * balance0 / _totalSupply; // using balances ensures pro-rata distribution  // ✓
    amount1 = liquidity * balance1 / _totalSupply; // using balances ensures pro-rata distribution  // ✓
    require(amount0 > 0 && amount1 > 0, 'UniswapV2: INSUFFICIENT_LIQUIDITY_BURNED');
    _burn(address(this), liquidity);
    _safeTransfer(_token0, to, amount0);
    _safeTransfer(_token1, to, amount1);
    balance0 = IERC20(_token0).balanceOf(address(this));
    balance1 = IERC20(_token1).balanceOf(address(this));

    _update(balance0, balance1, _reserve0, _reserve1);
    if (feeOn) kLast = uint(reserve0) * reserve1; // reserve0 and reserve1 are up-to-date  // ✓
    emit Burn(msg.sender, amount0, amount1, to);
}
```

---

### 6. swap() 函数

#### 修改前
```solidity
// this low-level function should be called from a contract which performs important safety checks
function swap(uint amount0Out, uint amount1Out, address to, bytes calldata data) external lock {
    require(amount0Out > 0 || amount1Out > 0, 'UniswapV2: INSUFFICIENT_OUTPUT_AMOUNT');
    (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // gas savings
    require(amount0Out < _reserve0 && amount1Out < _reserve1, 'UniswapV2: INSUFFICIENT_LIQUIDITY');

    uint balance0;
    uint balance1;
    { // scope for _token{0,1}, avoids stack too deep errors
        address _token0 = token0;
        address _token1 = token1;
        require(to != _token0 && to != _token1, 'UniswapV2: INVALID_TO');
        if (amount0Out > 0) _safeTransfer(_token0, to, amount0Out); // optimistically transfer tokens
        if (amount1Out > 0) _safeTransfer(_token1, to, amount1Out); // optimistically transfer tokens
        if (data.length > 0) IUniswapV2Callee(to).uniswapV2Call(msg.sender, amount0Out, amount1Out, data);
        balance0 = IERC20(_token0).balanceOf(address(this));
        balance1 = IERC20(_token1).balanceOf(address(this));
    }
    uint amount0In = balance0 > _reserve0 - amount0Out ? balance0 - (_reserve0 - amount0Out) : 0;
    uint amount1In = balance1 > _reserve1 - amount1Out ? balance1 - (_reserve1 - amount1Out) : 0;
    require(amount0In > 0 || amount1In > 0, 'UniswapV2: INSUFFICIENT_INPUT_AMOUNT');
    { // scope for reserve{0,1}Adjusted, avoids stack too deep errors
        uint balance0Adjusted = balance0.mul(1000).sub(amount0In.mul(3));  // ← 修改
        uint balance1Adjusted = balance1.mul(1000).sub(amount1In.mul(3));  // ← 修改
        require(balance0Adjusted.mul(balance1Adjusted) >= uint(_reserve0).mul(_reserve1).mul(1000**2), 'UniswapV2: K');  // ← 修改
    }

    _update(balance0, balance1, _reserve0, _reserve1);
    emit Swap(msg.sender, amount0In, amount1In, amount0Out, amount1Out, to);
}
```

#### 修改后
```solidity
// this low-level function should be called from a contract which performs important safety checks
function swap(uint amount0Out, uint amount1Out, address to, bytes calldata data) external lock {
    require(amount0Out > 0 || amount1Out > 0, 'UniswapV2: INSUFFICIENT_OUTPUT_AMOUNT');
    (uint112 _reserve0, uint112 _reserve1,) = getReserves(); // gas savings
    require(amount0Out < _reserve0 && amount1Out < _reserve1, 'UniswapV2: INSUFFICIENT_LIQUIDITY');

    uint balance0;
    uint balance1;
    { // scope for _token{0,1}, avoids stack too deep errors
        address _token0 = token0;
        address _token1 = token1;
        require(to != _token0 && to != _token1, 'UniswapV2: INVALID_TO');
        if (amount0Out > 0) _safeTransfer(_token0, to, amount0Out); // optimistically transfer tokens
        if (amount1Out > 0) _safeTransfer(_token1, to, amount1Out); // optimistically transfer tokens
        if (data.length > 0) IUniswapV2Callee(to).uniswapV2Call(msg.sender, amount0Out, amount1Out, data);
        balance0 = IERC20(_token0).balanceOf(address(this));
        balance1 = IERC20(_token1).balanceOf(address(this));
    }
    uint amount0In = balance0 > _reserve0 - amount0Out ? balance0 - (_reserve0 - amount0Out) : 0;
    uint amount1In = balance1 > _reserve1 - amount1Out ? balance1 - (_reserve1 - amount1Out) : 0;
    require(amount0In > 0 || amount1In > 0, 'UniswapV2: INSUFFICIENT_INPUT_AMOUNT');
    { // scope for reserve{0,1}Adjusted, avoids stack too deep errors
        uint balance0Adjusted = balance0 * 1000 - amount0In * 3;  // ✓
        uint balance1Adjusted = balance1 * 1000 - amount1In * 3;  // ✓
        require(balance0Adjusted * balance1Adjusted >= uint(_reserve0) * _reserve1 * 1000**2, 'UniswapV2: K');  // ✓
    }

    _update(balance0, balance1, _reserve0, _reserve1);
    emit Swap(msg.sender, amount0In, amount1In, amount0Out, amount1Out, to);
}
```

**复杂表达式替换**:
- `balance0.mul(1000).sub(amount0In.mul(3))` → `balance0 * 1000 - amount0In * 3`
- `balance0Adjusted.mul(balance1Adjusted)` → `balance0Adjusted * balance1Adjusted`
- `uint(_reserve0).mul(_reserve1).mul(1000**2)` → `uint(_reserve0) * _reserve1 * 1000**2`

---

### 7. _mintFee() 函数

#### 修改前
```solidity
// if fee is on, mint liquidity equivalent to 1/6th of the growth in sqrt(k)
function _mintFee(uint112 _reserve0, uint112 _reserve1) private returns (bool feeOn) {
    address feeTo = IUniswapV2Factory(factory).feeTo();
    feeOn = feeTo != address(0);
    uint _kLast = kLast; // gas savings
    if (feeOn) {
        if (_kLast != 0) {
            uint rootK = Math.sqrt(uint(_reserve0).mul(_reserve1));  // ← 修改
            uint rootKLast = Math.sqrt(_kLast);
            if (rootK > rootKLast) {
                uint numerator = totalSupply.mul(rootK.sub(rootKLast));  // ← 修改
                uint denominator = rootK.mul(5).add(rootKLast);  // ← 修改
                uint liquidity = numerator / denominator;
                if (liquidity > 0) _mint(feeTo, liquidity);
            }
        }
    } else if (_kLast != 0) {
        kLast = 0;
    }
}
```

#### 修改后
```solidity
// if fee is on, mint liquidity equivalent to 1/6th of the growth in sqrt(k)
function _mintFee(uint112 _reserve0, uint112 _reserve1) private returns (bool feeOn) {
    address feeTo = IUniswapV2Factory(factory).feeTo();
    feeOn = feeTo != address(0);
    uint _kLast = kLast; // gas savings
    if (feeOn) {
        if (_kLast != 0) {
            uint rootK = Math.sqrt(uint(_reserve0) * _reserve1);  // ✓
            uint rootKLast = Math.sqrt(_kLast);
            if (rootK > rootKLast) {
                uint numerator = totalSupply * (rootK - rootKLast);  // ✓
                uint denominator = rootK * 5 + rootKLast;  // ✓
                uint liquidity = numerator / denominator;
                if (liquidity > 0) _mint(feeTo, liquidity);
            }
        }
    } else if (_kLast != 0) {
        kLast = 0;
    }
}
```

---

## 完整修改清单

### UniswapV2Pair.sol 中所有需要修改的位置

| 行号 | 函数 | 原代码 | 修改后 |
|------|------|--------|--------|
| ~30 | 合约声明 | `using SafeMath for uint;` | 删除 |
| ~70 | update() | `uint112(-1)` | `type(uint112).max` |
| ~90 | mint() | `balance0.sub(_reserve0)` | `balance0 - _reserve0` |
| ~91 | mint() | `balance1.sub(_reserve1)` | `balance1 - _reserve1` |
| ~96 | mint() | `amount0.mul(amount1)` | `amount0 * amount1` |
| ~96 | mint() | `.sub(MINIMUM_LIQUIDITY)` | `- MINIMUM_LIQUIDITY` |
| ~99 | mint() | `amount0.mul(_totalSupply)` | `amount0 * _totalSupply` |
| ~99 | mint() | `amount1.mul(_totalSupply)` | `amount1 * _totalSupply` |
| ~105 | mint() | `uint(reserve0).mul(reserve1)` | `uint(reserve0) * reserve1` |
| ~118 | burn() | `liquidity.mul(balance0)` | `liquidity * balance0` |
| ~119 | burn() | `liquidity.mul(balance1)` | `liquidity * balance1` |
| ~130 | burn() | `uint(reserve0).mul(reserve1)` | `uint(reserve0) * reserve1` |
| ~162 | swap() | `balance0.mul(1000).sub(...)` | `balance0 * 1000 - ...` |
| ~163 | swap() | `balance1.mul(1000).sub(...)` | `balance1 * 1000 - ...` |
| ~164 | swap() | `.mul(...).mul(...)` | `* ... * ...` |
| ~178 | _mintFee() | `.mul(_reserve1)` | `* _reserve1` |
| ~181 | _mintFee() | `.mul(rootK.sub(...))` | `* (rootK - ...)` |
| ~182 | _mintFee() | `.mul(5).add(...)` | `* 5 + ...` |

**总计**: ~18 处修改

---

## 验证步骤

每修改完一个函数后：

```bash
# 1. 编译检查语法
forge build

# 2. 如果有错误，仔细检查括号匹配

# 3. 全部修改完成后运行测试
forge test
```

---

## 常见错误

### 错误 1: 括号不匹配
```solidity
// 错误
balance0 - _reserve0)

// 正确
balance0 - _reserve0
```

### 错误 2: 运算优先级
```solidity
// 可能有歧义
a * b + c / d

// 加括号明确
(a * b) + (c / d)
```

### 错误 3: 忘记转换类型
```solidity
// 原代码
uint(reserve0).mul(reserve1)

// 正确
uint(reserve0) * reserve1

// 错误（缺少类型转换）
reserve0 * reserve1  // 如果 reserve0 是 uint112
```

---

按照这个示例，你可以完成 UniswapV2Pair.sol 的所有修改！

pragma solidity ^0.8.20;

import "./interfaces/IUniswapV2Factory.sol";
import "./UniswapV2Pair.sol";

contract UniswapV2Factory is IUniswapV2Factory {
    // 协议费用接收地址（如果开启）
    address public feeTo;

    // 有权设置 feeTo 的地址
    address public feeToSetter;

    // 存储交易对映射： token0=>token1=>pair 地址
    // 注意：getPair[tokenA][tokenB] 和 getPair[tokenB][tokenA]返回相同地址
    mapping(address => mapping(address => address)) public getPair;
    // 所有交易对地址数组
    address[] public allPairs;

    constructor(address _feeToSetter) public {
        feeToSetter = _feeToSetter;
    }

    function allPairsLength() external view returns (uint) {
        return allPairs.length;
    }
    /**
     *@notice 创建交易对
     *@dev 使用CREAT2部署，确保地址可预测
     *@param tokenA 交易对tokenA
     *@param tokenB 交易对tokenB
     *@return pair 新建的交易对地址
     */
    function createPair(
        address tokenA,
        address tokenB
    ) external returns (address pair) {
        // 确保两个代币地址不同
        require(tokenA != tokenB, "UniswapV2: IDENTICAL_ADDRESSES");
        // 按地址大小排序，确保 token0 < token1
        (address token0, address token1) = tokenA < tokenB
            ? (tokenA, tokenB)
            : (tokenB, tokenA);
        // 确保 token0不是零地址
        require(token0 != address(0), "UniswapV2: ZERO_ADDRESS");
        // 确保该交易对尚未创建
        require(
            getPair[token0][token1] == address(0),
            "UniswapV2: PAIR_EXISTS"
        );
        // single check is sufficient
        // 获取UniswapV2Pair 合约的字节码
        bytes memory bytecode = type(UniswapV2Pair).creationCode;
        // 使用两个代币地址生成 salt
        bytes32 salt = keccak256(abi.encodePacked(token0, token1));
        // 使用CREATE2 部署合约
        assembly {
            pair := create2(0, add(bytecode, 32), mload(bytecode), salt)
        }
        // 初始化交易对
        IUniswapV2Pair(pair).initialize(token0, token1);
        // 双向存储映射
        getPair[token0][token1] = pair;
        getPair[token1][token0] = pair; // populate mapping in the reverse direction
        // 添加到数组
        allPairs.push(pair);
        // 触发事件
        emit PairCreated(token0, token1, pair, allPairs.length);
    }

    function setFeeTo(address _feeTo) external {
        require(msg.sender == feeToSetter, "UniswapV2: FORBIDDEN");
        feeTo = _feeTo;
    }

    function setFeeToSetter(address _feeToSetter) external {
        require(msg.sender == feeToSetter, "UniswapV2: FORBIDDEN");
        feeToSetter = _feeToSetter;
    }
}

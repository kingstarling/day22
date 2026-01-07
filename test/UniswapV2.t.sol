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

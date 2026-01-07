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
        UniswapV2Router02 router = new UniswapV2Router02(
            factory,
            address(weth)
        );
        console.log("UniswapV2Router02 deployed at:", address(router));

        console.log("\n=== Deployment Summary ===");
        console.log("Factory:", factory);
        console.log("WETH:", address(weth));
        console.log("Router:", address(router));

        vm.stopBroadcast();

        // 保存地址
        string memory addresses = string(
            abi.encodePacked(
                "FACTORY=",
                vm.toString(factory),
                "\n",
                "WETH=",
                vm.toString(address(weth)),
                "\n",
                "ROUTER=",
                vm.toString(address(router))
            )
        );
        vm.writeFile("deployments/periphery.txt", addresses);
    }
}

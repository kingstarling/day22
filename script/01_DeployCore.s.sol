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

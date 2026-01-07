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
        console.log(
            "pair = address(uint160(uint256(keccak256(abi.encodePacked("
        );
        console.log("    hex'ff',");
        console.log("    factory,");
        console.log("    keccak256(abi.encodePacked(token0, token1)),");
        console.log(
            "    hex'%s' // init code hash",
            vm.toString(abi.encodePacked(hash))
        );
        console.log(")))));");
    }
}

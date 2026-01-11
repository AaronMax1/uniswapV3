// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity =0.7.6; // 编译器版本声明
pragma abicoder v2; // 编译器版本声明

import '../core/libraries/LowGasSafeMath.sol'; // 导入依赖
import '../v2-core/interfaces/IUniswapV2Pair.sol'; // 导入依赖

import './interfaces/INonfungiblePositionManager.sol'; // 导入依赖

import './libraries/TransferHelper.sol'; // 导入依赖

import './interfaces/IV3Migrator.sol'; // 导入依赖
import './base/PeripheryImmutableState.sol'; // 导入依赖
import './base/Multicall.sol'; // 导入依赖
import './base/SelfPermit.sol'; // 导入依赖
import './interfaces/external/IWETH9.sol'; // 导入依赖
import './base/PoolInitializer.sol'; // 导入依赖

/// @title Uniswap V3 Migrator
contract V3Migrator is IV3Migrator, PeripheryImmutableState, PoolInitializer, Multicall, SelfPermit { // 开始块
    using LowGasSafeMath for uint256; // using 指令

    address public immutable nonfungiblePositionManager; // 变量声明

    constructor( // 构造函数声明
        address _factory, // 变量声明
        address _WETH9, // 变量声明
        address _nonfungiblePositionManager // 变量声明
    ) PeripheryImmutableState(_factory, _WETH9) { // 开始块
        nonfungiblePositionManager = _nonfungiblePositionManager; // 赋值或声明
    } // 结束块

    receive() external payable { // 开始块
        require(msg.sender == WETH9, 'Not WETH9'); // require 条件
    } // 结束块

    function migrate(MigrateParams calldata params) external override { // 开始块
        require(params.percentageToMigrate > 0, 'Percentage too small'); // require 条件
        require(params.percentageToMigrate <= 100, 'Percentage too large'); // require 条件

        // burn v2 liquidity to this address
        IUniswapV2Pair(params.pair).transferFrom(msg.sender, params.pair, params.liquidityToMigrate); // 语句
        (uint256 amount0V2, uint256 amount1V2) = IUniswapV2Pair(params.pair).burn(address(this)); // 赋值或声明

        // calculate the amounts to migrate to v3
        uint256 amount0V2ToMigrate = amount0V2.mul(params.percentageToMigrate) / 100; // 赋值或声明
        uint256 amount1V2ToMigrate = amount1V2.mul(params.percentageToMigrate) / 100; // 赋值或声明

        // approve the position manager up to the maximum token amounts
        TransferHelper.safeApprove(params.token0, nonfungiblePositionManager, amount0V2ToMigrate); // 语句
        TransferHelper.safeApprove(params.token1, nonfungiblePositionManager, amount1V2ToMigrate); // 语句

        // mint v3 position
        (, , uint256 amount0V3, uint256 amount1V3) = // 赋值或声明
            INonfungiblePositionManager(nonfungiblePositionManager).mint( // 语句
                INonfungiblePositionManager.MintParams({ // 开始块
                    token0: params.token0, // 语句
                    token1: params.token1, // 语句
                    fee: params.fee, // 语句
                    tickLower: params.tickLower, // 语句
                    tickUpper: params.tickUpper, // 语句
                    amount0Desired: amount0V2ToMigrate, // 语句
                    amount1Desired: amount1V2ToMigrate, // 语句
                    amount0Min: params.amount0Min, // 语句
                    amount1Min: params.amount1Min, // 语句
                    recipient: params.recipient, // 语句
                    deadline: params.deadline // 语句
                }) // 结束块
            ); // 语句

        // if necessary, clear allowance and refund dust
        if (amount0V3 < amount0V2) { // 开始块
            if (amount0V3 < amount0V2ToMigrate) { // 开始块
                TransferHelper.safeApprove(params.token0, nonfungiblePositionManager, 0); // 语句
            } // 结束块

            uint256 refund0 = amount0V2 - amount0V3; // 赋值或声明
            if (params.refundAsETH && params.token0 == WETH9) { // 开始块
                IWETH9(WETH9).withdraw(refund0); // 语句
                TransferHelper.safeTransferETH(msg.sender, refund0); // 语句
            } else { // 结束块
                TransferHelper.safeTransfer(params.token0, msg.sender, refund0); // 语句
            } // 结束块
        } // 结束块
        if (amount1V3 < amount1V2) { // 开始块
            if (amount1V3 < amount1V2ToMigrate) { // 开始块
                TransferHelper.safeApprove(params.token1, nonfungiblePositionManager, 0); // 语句
            } // 结束块

            uint256 refund1 = amount1V2 - amount1V3; // 赋值或声明
            if (params.refundAsETH && params.token1 == WETH9) { // 开始块
                IWETH9(WETH9).withdraw(refund1); // 语句
                TransferHelper.safeTransferETH(msg.sender, refund1); // 语句
            } else { // 结束块
                TransferHelper.safeTransfer(params.token1, msg.sender, refund1); // 语句
            } // 结束块
        } // 结束块
    } // 结束块
} // 结束块

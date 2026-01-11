// SPDX-License-Identifier: BUSL-1.1
pragma solidity =0.7.6; // 编译器版本声明

import './interfaces/IUniswapV3PoolDeployer.sol'; // 导入依赖

import './UniswapV3Pool.sol'; // 导入依赖

contract UniswapV3PoolDeployer is IUniswapV3PoolDeployer { // 开始块
    struct Parameters { // 开始块
        address factory; // 变量声明
        address token0; // 变量声明
        address token1; // 变量声明
        uint24 fee; // 语句
        int24 tickSpacing; // 语句
    } // 结束块

    /// @inheritdoc IUniswapV3PoolDeployer
    Parameters public override parameters; // 语句

    /// @dev Deploys a pool with the given parameters by transiently setting the parameters storage slot and then
    /// clearing it after deploying the pool.
    /// @param factory The contract address of the Uniswap V3 factory
    /// @param token0 The first token of the pool by address sort order
    /// @param token1 The second token of the pool by address sort order
    /// @param fee The fee collected upon every swap in the pool, denominated in hundredths of a bip
    /// @param tickSpacing The spacing between usable ticks
    function deploy( // 函数声明
        address factory, // 变量声明
        address token0, // 变量声明
        address token1, // 变量声明
        uint24 fee, // 语句
        int24 tickSpacing // 语句
    ) internal returns (address pool) { // 开始块
        parameters = Parameters({factory: factory, token0: token0, token1: token1, fee: fee, tickSpacing: tickSpacing}); // 赋值或声明
        pool = address(new UniswapV3Pool{salt: keccak256(abi.encode(token0, token1, fee))}()); // 赋值或声明
        delete parameters; // 语句
    } // 结束块
} // 结束块

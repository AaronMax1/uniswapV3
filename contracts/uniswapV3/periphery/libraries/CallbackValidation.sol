// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity =0.7.6; // 编译器版本声明

import '../../core/interfaces/IUniswapV3Pool.sol'; // 导入依赖
import './PoolAddress.sol'; // 导入依赖

/// @notice Provides validation for callbacks from Uniswap V3 Pools
library CallbackValidation { // 开始块
    /// @notice Returns the address of a valid Uniswap V3 Pool
    /// @param factory The contract address of the Uniswap V3 factory
    /// @param tokenA The contract address of either token0 or token1
    /// @param tokenB The contract address of the other token
    /// @param fee The fee collected upon every swap in the pool, denominated in hundredths of a bip
    /// @return pool The V3 pool contract address
    function verifyCallback( // 函数声明
        address factory, // 变量声明
        address tokenA, // 变量声明
        address tokenB, // 变量声明
        uint24 fee // 语句
    ) internal view returns (IUniswapV3Pool pool) { // 开始块
        return verifyCallback(factory, PoolAddress.getPoolKey(tokenA, tokenB, fee)); // 返回语句
    } // 结束块

    /// @notice Returns the address of a valid Uniswap V3 Pool
    /// @param factory The contract address of the Uniswap V3 factory
    /// @param poolKey The identifying key of the V3 pool
    /// @return pool The V3 pool contract address
    function verifyCallback(address factory, PoolAddress.PoolKey memory poolKey) // 函数声明
        internal // 语句
        view // 语句
        returns (IUniswapV3Pool pool) // 语句
    { // 开始块
        pool = IUniswapV3Pool(PoolAddress.computeAddress(factory, poolKey)); // 赋值或声明
        require(msg.sender == address(pool)); // require 条件
    } // 结束块
} // 结束块

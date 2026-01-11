// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

/// @title Provides functions for deriving a pool address from the factory, tokens, and the fee
library PoolAddress { // 开始块
    bytes32 internal constant POOL_INIT_CODE_HASH = 0xe34f199b19b2b4f47f68442619d555527d244f78a3297ea89325f843f87b8b54; // 赋值或声明

    /// @notice The identifying key of the pool
    struct PoolKey { // 开始块
        address token0; // 变量声明
        address token1; // 变量声明
        uint24 fee; // 语句
    } // 结束块

    /// @notice Returns PoolKey: the ordered tokens with the matched fee levels
    /// @param tokenA The first token of a pool, unsorted
    /// @param tokenB The second token of a pool, unsorted
    /// @param fee The fee level of the pool
    /// @return Poolkey The pool details with ordered token0 and token1 assignments
    function getPoolKey( // 函数声明
        address tokenA, // 变量声明
        address tokenB, // 变量声明
        uint24 fee // 语句
    ) internal pure returns (PoolKey memory) { // 开始块
        if (tokenA > tokenB) (tokenA, tokenB) = (tokenB, tokenA); // if 分支
        return PoolKey({token0: tokenA, token1: tokenB, fee: fee}); // 返回语句
    } // 结束块

    /// @notice Deterministically computes the pool address given the factory and PoolKey
    /// @param factory The Uniswap V3 factory contract address
    /// @param key The PoolKey
    /// @return pool The contract address of the V3 pool
    function computeAddress(address factory, PoolKey memory key) internal pure returns (address pool) { // 开始块
        require(key.token0 < key.token1); // require 条件
        pool = address( // 赋值或声明
            uint256( // 语句
                keccak256( // 语句
                    abi.encodePacked( // 语句
                        hex'ff', // 语句
                        factory, // 语句
                        keccak256(abi.encode(key.token0, key.token1, key.fee)), // 语句
                        POOL_INIT_CODE_HASH // 语句
                    ) // 语句
                ) // 语句
            ) // 语句
        ); // 语句
    } // 结束块
} // 结束块

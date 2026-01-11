// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.6.0 <0.8.0; // 编译器版本声明

import './BytesLib.sol'; // 导入依赖

/// @title Functions for manipulating path data for multihop swaps
library Path { // 开始块
    using BytesLib for bytes; // using 指令

    /// @dev The length of the bytes encoded address
    uint256 private constant ADDR_SIZE = 20; // 赋值或声明
    /// @dev The length of the bytes encoded fee
    uint256 private constant FEE_SIZE = 3; // 赋值或声明

    /// @dev The offset of a single token address and pool fee
    uint256 private constant NEXT_OFFSET = ADDR_SIZE + FEE_SIZE; // 赋值或声明
    /// @dev The offset of an encoded pool key
    uint256 private constant POP_OFFSET = NEXT_OFFSET + ADDR_SIZE; // 赋值或声明
    /// @dev The minimum length of an encoding that contains 2 or more pools
    uint256 private constant MULTIPLE_POOLS_MIN_LENGTH = POP_OFFSET + NEXT_OFFSET; // 赋值或声明

    /// @notice Returns true iff the path contains two or more pools
    /// @param path The encoded swap path
    /// @return True if path contains two or more pools, otherwise false
    function hasMultiplePools(bytes memory path) internal pure returns (bool) { // 开始块
        return path.length >= MULTIPLE_POOLS_MIN_LENGTH; // 返回语句
    } // 结束块

    /// @notice Returns the number of pools in the path
    /// @param path The encoded swap path
    /// @return The number of pools in the path
    function numPools(bytes memory path) internal pure returns (uint256) { // 开始块
        // Ignore the first token address. From then on every fee and token offset indicates a pool.
        return ((path.length - ADDR_SIZE) / NEXT_OFFSET); // 返回语句
    } // 结束块

    /// @notice Decodes the first pool in path
    /// @param path The bytes encoded swap path
    /// @return tokenA The first token of the given pool
    /// @return tokenB The second token of the given pool
    /// @return fee The fee level of the pool
    function decodeFirstPool(bytes memory path) // 函数声明
        internal // 语句
        pure // 语句
        returns ( // 语句
            address tokenA, // 变量声明
            address tokenB, // 变量声明
            uint24 fee // 语句
        ) // 语句
    { // 开始块
        tokenA = path.toAddress(0); // 赋值或声明
        fee = path.toUint24(ADDR_SIZE); // 赋值或声明
        tokenB = path.toAddress(NEXT_OFFSET); // 赋值或声明
    } // 结束块

    /// @notice Gets the segment corresponding to the first pool in the path
    /// @param path The bytes encoded swap path
    /// @return The segment containing all data necessary to target the first pool in the path
    function getFirstPool(bytes memory path) internal pure returns (bytes memory) { // 开始块
        return path.slice(0, POP_OFFSET); // 返回语句
    } // 结束块

    /// @notice Skips a token + fee element from the buffer and returns the remainder
    /// @param path The swap path
    /// @return The remaining token + fee elements in the path
    function skipToken(bytes memory path) internal pure returns (bytes memory) { // 开始块
        return path.slice(NEXT_OFFSET, path.length - NEXT_OFFSET); // 返回语句
    } // 结束块
} // 结束块

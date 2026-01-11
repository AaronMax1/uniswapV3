// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

/// @title BitMath
/// @dev This library provides functionality for computing bit properties of an unsigned integer
library BitMath { // 开始块
    /// @notice Returns the index of the most significant bit of the number,
    ///     where the least significant bit is at index 0 and the most significant bit is at index 255
    /// @dev The function satisfies the property:
    ///     x >= 2**mostSignificantBit(x) and x < 2**(mostSignificantBit(x)+1)
    /// @param x the value for which to compute the most significant bit, must be greater than 0
    /// @return r the index of the most significant bit
    function mostSignificantBit(uint256 x) internal pure returns (uint8 r) { // 开始块
        require(x > 0); // require 条件

        if (x >= 0x100000000000000000000000000000000) { // 开始块
            x >>= 128; // 赋值或声明
            r += 128; // 赋值或声明
        } // 结束块
        if (x >= 0x10000000000000000) { // 开始块
            x >>= 64; // 赋值或声明
            r += 64; // 赋值或声明
        } // 结束块
        if (x >= 0x100000000) { // 开始块
            x >>= 32; // 赋值或声明
            r += 32; // 赋值或声明
        } // 结束块
        if (x >= 0x10000) { // 开始块
            x >>= 16; // 赋值或声明
            r += 16; // 赋值或声明
        } // 结束块
        if (x >= 0x100) { // 开始块
            x >>= 8; // 赋值或声明
            r += 8; // 赋值或声明
        } // 结束块
        if (x >= 0x10) { // 开始块
            x >>= 4; // 赋值或声明
            r += 4; // 赋值或声明
        } // 结束块
        if (x >= 0x4) { // 开始块
            x >>= 2; // 赋值或声明
            r += 2; // 赋值或声明
        } // 结束块
        if (x >= 0x2) r += 1; // if 分支
    } // 结束块

    /// @notice Returns the index of the least significant bit of the number,
    ///     where the least significant bit is at index 0 and the most significant bit is at index 255
    /// @dev The function satisfies the property:
    ///     (x & 2**leastSignificantBit(x)) != 0 and (x & (2**(leastSignificantBit(x)) - 1)) == 0)
    /// @param x the value for which to compute the least significant bit, must be greater than 0
    /// @return r the index of the least significant bit
    function leastSignificantBit(uint256 x) internal pure returns (uint8 r) { // 开始块
        require(x > 0); // require 条件

        r = 255; // 赋值或声明
        if (x & type(uint128).max > 0) { // 开始块
            r -= 128; // 赋值或声明
        } else { // 结束块
            x >>= 128; // 赋值或声明
        } // 结束块
        if (x & type(uint64).max > 0) { // 开始块
            r -= 64; // 赋值或声明
        } else { // 结束块
            x >>= 64; // 赋值或声明
        } // 结束块
        if (x & type(uint32).max > 0) { // 开始块
            r -= 32; // 赋值或声明
        } else { // 结束块
            x >>= 32; // 赋值或声明
        } // 结束块
        if (x & type(uint16).max > 0) { // 开始块
            r -= 16; // 赋值或声明
        } else { // 结束块
            x >>= 16; // 赋值或声明
        } // 结束块
        if (x & type(uint8).max > 0) { // 开始块
            r -= 8; // 赋值或声明
        } else { // 结束块
            x >>= 8; // 赋值或声明
        } // 结束块
        if (x & 0xf > 0) { // 开始块
            r -= 4; // 赋值或声明
        } else { // 结束块
            x >>= 4; // 赋值或声明
        } // 结束块
        if (x & 0x3 > 0) { // 开始块
            r -= 2; // 赋值或声明
        } else { // 结束块
            x >>= 2; // 赋值或声明
        } // 结束块
        if (x & 0x1 > 0) r -= 1; // if 分支
    } // 结束块
} // 结束块

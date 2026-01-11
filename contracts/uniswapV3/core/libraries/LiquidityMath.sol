// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

/// @title Math library for liquidity
library LiquidityMath { // 开始块
    /// @notice Add a signed liquidity delta to liquidity and revert if it overflows or underflows
    /// @param x The liquidity before change
    /// @param y The delta by which liquidity should be changed
    /// @return z The liquidity delta
    function addDelta(uint128 x, int128 y) internal pure returns (uint128 z) { // 开始块
        if (y < 0) { // 开始块
            require((z = x - uint128(-y)) < x, 'LS'); // require 条件
        } else { // 结束块
            require((z = x + uint128(y)) >= x, 'LA'); // require 条件
        } // 结束块
    } // 结束块
} // 结束块

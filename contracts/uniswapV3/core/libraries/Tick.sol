// SPDX-License-Identifier: BUSL-1.1
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

import './LowGasSafeMath.sol'; // 导入依赖
import './SafeCast.sol'; // 导入依赖

import './TickMath.sol'; // 导入依赖
import './LiquidityMath.sol'; // 导入依赖

/// @title Tick
/// @notice Contains functions for managing tick processes and relevant calculations
library Tick { // 开始块
    using LowGasSafeMath for int256; // using 指令
    using SafeCast for int256; // using 指令

    // info stored for each initialized individual tick
    struct Info { // 开始块
        // the total position liquidity that references this tick
        uint128 liquidityGross; // 语句
        // amount of net liquidity added (subtracted) when tick is crossed from left to right (right to left),
        int128 liquidityNet; // 语句
        // fee growth per unit of liquidity on the _other_ side of this tick (relative to the current tick)
        // only has relative meaning, not absolute — the value depends on when the tick is initialized
        uint256 feeGrowthOutside0X128; // 语句
        uint256 feeGrowthOutside1X128; // 语句
        // the cumulative tick value on the other side of the tick
        int56 tickCumulativeOutside; // 语句
        // the seconds per unit of liquidity on the _other_ side of this tick (relative to the current tick)
        // only has relative meaning, not absolute — the value depends on when the tick is initialized
        uint160 secondsPerLiquidityOutsideX128; // 语句
        // the seconds spent on the other side of the tick (relative to the current tick)
        // only has relative meaning, not absolute — the value depends on when the tick is initialized
        uint32 secondsOutside; // 语句
        // true iff the tick is initialized, i.e. the value is exactly equivalent to the expression liquidityGross != 0
        // these 8 bits are set to prevent fresh sstores when crossing newly initialized ticks
        bool initialized; // 变量声明
    } // 结束块

    /// @notice Derives max liquidity per tick from given tick spacing
    /// @dev Executed within the pool constructor
    /// @param tickSpacing The amount of required tick separation, realized in multiples of `tickSpacing`
    ///     e.g., a tickSpacing of 3 requires ticks to be initialized every 3rd tick i.e., ..., -6, -3, 0, 3, 6, ...
    /// @return The max liquidity per tick
    function tickSpacingToMaxLiquidityPerTick(int24 tickSpacing) internal pure returns (uint128) { // 开始块
        int24 minTick = (TickMath.MIN_TICK / tickSpacing) * tickSpacing; // 赋值或声明
        int24 maxTick = (TickMath.MAX_TICK / tickSpacing) * tickSpacing; // 赋值或声明
        uint24 numTicks = uint24((maxTick - minTick) / tickSpacing) + 1; // 赋值或声明
        return type(uint128).max / numTicks; // 返回语句
    } // 结束块

    /// @notice Retrieves fee growth data
    /// @param self The mapping containing all tick information for initialized ticks
    /// @param tickLower The lower tick boundary of the position
    /// @param tickUpper The upper tick boundary of the position
    /// @param tickCurrent The current tick
    /// @param feeGrowthGlobal0X128 The all-time global fee growth, per unit of liquidity, in token0
    /// @param feeGrowthGlobal1X128 The all-time global fee growth, per unit of liquidity, in token1
    /// @return feeGrowthInside0X128 The all-time fee growth in token0, per unit of liquidity, inside the position's tick boundaries
    /// @return feeGrowthInside1X128 The all-time fee growth in token1, per unit of liquidity, inside the position's tick boundaries
    function getFeeGrowthInside( // 函数声明
        mapping(int24 => Tick.Info) storage self, // 变量声明
        int24 tickLower, // 语句
        int24 tickUpper, // 语句
        int24 tickCurrent, // 语句
        uint256 feeGrowthGlobal0X128, // 语句
        uint256 feeGrowthGlobal1X128 // 语句
    ) internal view returns (uint256 feeGrowthInside0X128, uint256 feeGrowthInside1X128) { // 开始块
        Info storage lower = self[tickLower]; // 赋值或声明
        Info storage upper = self[tickUpper]; // 赋值或声明

        // calculate fee growth below
        uint256 feeGrowthBelow0X128; // 语句
        uint256 feeGrowthBelow1X128; // 语句
        if (tickCurrent >= tickLower) { // 开始块
            feeGrowthBelow0X128 = lower.feeGrowthOutside0X128; // 赋值或声明
            feeGrowthBelow1X128 = lower.feeGrowthOutside1X128; // 赋值或声明
        } else { // 结束块
            feeGrowthBelow0X128 = feeGrowthGlobal0X128 - lower.feeGrowthOutside0X128; // 赋值或声明
            feeGrowthBelow1X128 = feeGrowthGlobal1X128 - lower.feeGrowthOutside1X128; // 赋值或声明
        } // 结束块

        // calculate fee growth above
        uint256 feeGrowthAbove0X128; // 语句
        uint256 feeGrowthAbove1X128; // 语句
        if (tickCurrent < tickUpper) { // 开始块
            feeGrowthAbove0X128 = upper.feeGrowthOutside0X128; // 赋值或声明
            feeGrowthAbove1X128 = upper.feeGrowthOutside1X128; // 赋值或声明
        } else { // 结束块
            feeGrowthAbove0X128 = feeGrowthGlobal0X128 - upper.feeGrowthOutside0X128; // 赋值或声明
            feeGrowthAbove1X128 = feeGrowthGlobal1X128 - upper.feeGrowthOutside1X128; // 赋值或声明
        } // 结束块

        feeGrowthInside0X128 = feeGrowthGlobal0X128 - feeGrowthBelow0X128 - feeGrowthAbove0X128; // 赋值或声明
        feeGrowthInside1X128 = feeGrowthGlobal1X128 - feeGrowthBelow1X128 - feeGrowthAbove1X128; // 赋值或声明
    } // 结束块

    /// @notice Updates a tick and returns true if the tick was flipped from initialized to uninitialized, or vice versa
    /// @param self The mapping containing all tick information for initialized ticks
    /// @param tick The tick that will be updated
    /// @param tickCurrent The current tick
    /// @param liquidityDelta A new amount of liquidity to be added (subtracted) when tick is crossed from left to right (right to left)
    /// @param feeGrowthGlobal0X128 The all-time global fee growth, per unit of liquidity, in token0
    /// @param feeGrowthGlobal1X128 The all-time global fee growth, per unit of liquidity, in token1
    /// @param secondsPerLiquidityCumulativeX128 The all-time seconds per max(1, liquidity) of the pool
    /// @param tickCumulative The tick * time elapsed since the pool was first initialized
    /// @param time The current block timestamp cast to a uint32
    /// @param upper true for updating a position's upper tick, or false for updating a position's lower tick
    /// @param maxLiquidity The maximum liquidity allocation for a single tick
    /// @return flipped Whether the tick was flipped from initialized to uninitialized, or vice versa
    function update( // 函数声明
        mapping(int24 => Tick.Info) storage self, // 变量声明
        int24 tick, // 语句
        int24 tickCurrent, // 语句
        int128 liquidityDelta, // 语句
        uint256 feeGrowthGlobal0X128, // 语句
        uint256 feeGrowthGlobal1X128, // 语句
        uint160 secondsPerLiquidityCumulativeX128, // 语句
        int56 tickCumulative, // 语句
        uint32 time, // 语句
        bool upper, // 变量声明
        uint128 maxLiquidity // 语句
    ) internal returns (bool flipped) { // 开始块
        Tick.Info storage info = self[tick]; // 赋值或声明

        uint128 liquidityGrossBefore = info.liquidityGross; // 赋值或声明
        uint128 liquidityGrossAfter = LiquidityMath.addDelta(liquidityGrossBefore, liquidityDelta); // 赋值或声明

        require(liquidityGrossAfter <= maxLiquidity, 'LO'); // require 条件

        flipped = (liquidityGrossAfter == 0) != (liquidityGrossBefore == 0); // 赋值或声明

        if (liquidityGrossBefore == 0) { // 开始块
            // by convention, we assume that all growth before a tick was initialized happened _below_ the tick
            if (tick <= tickCurrent) { // 开始块
                info.feeGrowthOutside0X128 = feeGrowthGlobal0X128; // 赋值或声明
                info.feeGrowthOutside1X128 = feeGrowthGlobal1X128; // 赋值或声明
                info.secondsPerLiquidityOutsideX128 = secondsPerLiquidityCumulativeX128; // 赋值或声明
                info.tickCumulativeOutside = tickCumulative; // 赋值或声明
                info.secondsOutside = time; // 赋值或声明
            } // 结束块
            info.initialized = true; // 赋值或声明
        } // 结束块

        info.liquidityGross = liquidityGrossAfter; // 赋值或声明

        // when the lower (upper) tick is crossed left to right (right to left), liquidity must be added (removed)
        info.liquidityNet = upper // 赋值或声明
            ? int256(info.liquidityNet).sub(liquidityDelta).toInt128() // 语句
            : int256(info.liquidityNet).add(liquidityDelta).toInt128(); // 语句
    } // 结束块

    /// @notice Clears tick data
    /// @param self The mapping containing all initialized tick information for initialized ticks
    /// @param tick The tick that will be cleared
    function clear(mapping(int24 => Tick.Info) storage self, int24 tick) internal { // 开始块
        delete self[tick]; // 语句
    } // 结束块

    /// @notice Transitions to next tick as needed by price movement
    /// @param self The mapping containing all tick information for initialized ticks
    /// @param tick The destination tick of the transition
    /// @param feeGrowthGlobal0X128 The all-time global fee growth, per unit of liquidity, in token0
    /// @param feeGrowthGlobal1X128 The all-time global fee growth, per unit of liquidity, in token1
    /// @param secondsPerLiquidityCumulativeX128 The current seconds per liquidity
    /// @param tickCumulative The tick * time elapsed since the pool was first initialized
    /// @param time The current block.timestamp
    /// @return liquidityNet The amount of liquidity added (subtracted) when tick is crossed from left to right (right to left)
    function cross( // 函数声明
        mapping(int24 => Tick.Info) storage self, // 变量声明
        int24 tick, // 语句
        uint256 feeGrowthGlobal0X128, // 语句
        uint256 feeGrowthGlobal1X128, // 语句
        uint160 secondsPerLiquidityCumulativeX128, // 语句
        int56 tickCumulative, // 语句
        uint32 time // 语句
    ) internal returns (int128 liquidityNet) { // 开始块
        Tick.Info storage info = self[tick]; // 赋值或声明
        info.feeGrowthOutside0X128 = feeGrowthGlobal0X128 - info.feeGrowthOutside0X128; // 赋值或声明
        info.feeGrowthOutside1X128 = feeGrowthGlobal1X128 - info.feeGrowthOutside1X128; // 赋值或声明
        info.secondsPerLiquidityOutsideX128 = secondsPerLiquidityCumulativeX128 - info.secondsPerLiquidityOutsideX128; // 赋值或声明
        info.tickCumulativeOutside = tickCumulative - info.tickCumulativeOutside; // 赋值或声明
        info.secondsOutside = time - info.secondsOutside; // 赋值或声明
        liquidityNet = info.liquidityNet; // 赋值或声明
    } // 结束块
} // 结束块

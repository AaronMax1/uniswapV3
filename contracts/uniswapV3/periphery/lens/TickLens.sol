// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明
pragma abicoder v2; // 编译器版本声明

import '../../core/interfaces/IUniswapV3Pool.sol'; // 导入依赖

import '../interfaces/ITickLens.sol'; // 导入依赖

/// @title Tick Lens contract
contract TickLens is ITickLens { // 开始块
    /// @inheritdoc ITickLens
    function getPopulatedTicksInWord(address pool, int16 tickBitmapIndex) // 函数声明
        public // 语句
        view // 语句
        override // 语句
        returns (PopulatedTick[] memory populatedTicks) // 语句
    { // 开始块
        // fetch bitmap
        uint256 bitmap = IUniswapV3Pool(pool).tickBitmap(tickBitmapIndex); // 赋值或声明

        // calculate the number of populated ticks
        uint256 numberOfPopulatedTicks; // 语句
        for (uint256 i = 0; i < 256; i++) { // 开始块
            if (bitmap & (1 << i) > 0) numberOfPopulatedTicks++; // if 分支
        } // 结束块

        // fetch populated tick data
        int24 tickSpacing = IUniswapV3Pool(pool).tickSpacing(); // 赋值或声明
        populatedTicks = new PopulatedTick[](numberOfPopulatedTicks); // 赋值或声明
        for (uint256 i = 0; i < 256; i++) { // 开始块
            if (bitmap & (1 << i) > 0) { // 开始块
                int24 populatedTick = ((int24(tickBitmapIndex) << 8) + int24(i)) * tickSpacing; // 赋值或声明
                (uint128 liquidityGross, int128 liquidityNet, , , , , , ) = IUniswapV3Pool(pool).ticks(populatedTick); // 赋值或声明
                populatedTicks[--numberOfPopulatedTicks] = PopulatedTick({ // 开始块
                    tick: populatedTick, // 语句
                    liquidityNet: liquidityNet, // 语句
                    liquidityGross: liquidityGross // 语句
                }); // 结束块
            } // 结束块
        } // 结束块
    } // 结束块
} // 结束块

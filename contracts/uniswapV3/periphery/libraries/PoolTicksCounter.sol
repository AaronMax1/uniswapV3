// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.6.0 <0.8.0; // 编译器版本声明

import '../../core/interfaces/IUniswapV3Pool.sol'; // 导入依赖

library PoolTicksCounter { // 开始块
    /// @dev This function counts the number of initialized ticks that would incur a gas cost between tickBefore and tickAfter.
    /// When tickBefore and/or tickAfter themselves are initialized, the logic over whether we should count them depends on the
    /// direction of the swap. If we are swapping upwards (tickAfter > tickBefore) we don't want to count tickBefore but we do
    /// want to count tickAfter. The opposite is true if we are swapping downwards.
    function countInitializedTicksCrossed( // 函数声明
        IUniswapV3Pool self, // 语句
        int24 tickBefore, // 语句
        int24 tickAfter // 语句
    ) internal view returns (uint32 initializedTicksCrossed) { // 开始块
        int16 wordPosLower; // 语句
        int16 wordPosHigher; // 语句
        uint8 bitPosLower; // 语句
        uint8 bitPosHigher; // 语句
        bool tickBeforeInitialized; // 变量声明
        bool tickAfterInitialized; // 变量声明

        { // 开始块
            // Get the key and offset in the tick bitmap of the active tick before and after the swap.
            int16 wordPos = int16((tickBefore / self.tickSpacing()) >> 8); // 赋值或声明
            uint8 bitPos = uint8((tickBefore / self.tickSpacing()) % 256); // 赋值或声明

            int16 wordPosAfter = int16((tickAfter / self.tickSpacing()) >> 8); // 赋值或声明
            uint8 bitPosAfter = uint8((tickAfter / self.tickSpacing()) % 256); // 赋值或声明

            // In the case where tickAfter is initialized, we only want to count it if we are swapping downwards.
            // If the initializable tick after the swap is initialized, our original tickAfter is a
            // multiple of tick spacing, and we are swapping downwards we know that tickAfter is initialized
            // and we shouldn't count it.
            tickAfterInitialized = // 赋值或声明
                ((self.tickBitmap(wordPosAfter) & (1 << bitPosAfter)) > 0) && // 语句
                ((tickAfter % self.tickSpacing()) == 0) && // 赋值或声明
                (tickBefore > tickAfter); // 语句

            // In the case where tickBefore is initialized, we only want to count it if we are swapping upwards.
            // Use the same logic as above to decide whether we should count tickBefore or not.
            tickBeforeInitialized = // 赋值或声明
                ((self.tickBitmap(wordPos) & (1 << bitPos)) > 0) && // 语句
                ((tickBefore % self.tickSpacing()) == 0) && // 赋值或声明
                (tickBefore < tickAfter); // 语句

            if (wordPos < wordPosAfter || (wordPos == wordPosAfter && bitPos <= bitPosAfter)) { // 开始块
                wordPosLower = wordPos; // 赋值或声明
                bitPosLower = bitPos; // 赋值或声明
                wordPosHigher = wordPosAfter; // 赋值或声明
                bitPosHigher = bitPosAfter; // 赋值或声明
            } else { // 结束块
                wordPosLower = wordPosAfter; // 赋值或声明
                bitPosLower = bitPosAfter; // 赋值或声明
                wordPosHigher = wordPos; // 赋值或声明
                bitPosHigher = bitPos; // 赋值或声明
            } // 结束块
        } // 结束块

        // Count the number of initialized ticks crossed by iterating through the tick bitmap.
        // Our first mask should include the lower tick and everything to its left.
        uint256 mask = type(uint256).max << bitPosLower; // 赋值或声明
        while (wordPosLower <= wordPosHigher) { // 开始块
            // If we're on the final tick bitmap page, ensure we only count up to our
            // ending tick.
            if (wordPosLower == wordPosHigher) { // 开始块
                mask = mask & (type(uint256).max >> (255 - bitPosHigher)); // 赋值或声明
            } // 结束块

            uint256 masked = self.tickBitmap(wordPosLower) & mask; // 赋值或声明
            initializedTicksCrossed += countOneBits(masked); // 赋值或声明
            wordPosLower++; // 语句
            // Reset our mask so we consider all bits on the next iteration.
            mask = type(uint256).max; // 赋值或声明
        } // 结束块

        if (tickAfterInitialized) { // 开始块
            initializedTicksCrossed -= 1; // 赋值或声明
        } // 结束块

        if (tickBeforeInitialized) { // 开始块
            initializedTicksCrossed -= 1; // 赋值或声明
        } // 结束块

        return initializedTicksCrossed; // 返回语句
    } // 结束块

    function countOneBits(uint256 x) private pure returns (uint16) { // 开始块
        uint16 bits = 0; // 赋值或声明
        while (x != 0) { // 开始块
            bits++; // 语句
            x &= (x - 1); // 赋值或声明
        } // 结束块
        return bits; // 返回语句
    } // 结束块
} // 结束块

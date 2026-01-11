// SPDX-License-Identifier: BUSL-1.1
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

import './BitMath.sol'; // 导入依赖

/// @title Packed tick initialized state library
/// @notice Stores a packed mapping of tick index to its initialized state
/// @dev The mapping uses int16 for keys since ticks are represented as int24 and there are 256 (2^8) values per word.
library TickBitmap { // 开始块
    /// @notice Computes the position in the mapping where the initialized bit for a tick lives
    /// @param tick The tick for which to compute the position
    /// @return wordPos The key in the mapping containing the word in which the bit is stored
    /// @return bitPos The bit position in the word where the flag is stored
    function position(int24 tick) private pure returns (int16 wordPos, uint8 bitPos) { // 开始块
        wordPos = int16(tick >> 8); // 赋值或声明
        bitPos = uint8(tick % 256); // 赋值或声明
    } // 结束块

    /// @notice Flips the initialized state for a given tick from false to true, or vice versa
    /// @param self The mapping in which to flip the tick
    /// @param tick The tick to flip
    /// @param tickSpacing The spacing between usable ticks
    function flipTick( // 函数声明
        mapping(int16 => uint256) storage self, // 变量声明
        int24 tick, // 语句
        int24 tickSpacing // 语句
    ) internal { // 开始块
        require(tick % tickSpacing == 0); // ensure that the tick is spaced
        (int16 wordPos, uint8 bitPos) = position(tick / tickSpacing); // 赋值或声明
        uint256 mask = 1 << bitPos; // 赋值或声明
        self[wordPos] ^= mask; // 赋值或声明
    } // 结束块

    /// @notice Returns the next initialized tick contained in the same word (or adjacent word) as the tick that is either
    /// to the left (less than or equal to) or right (greater than) of the given tick
    /// @param self The mapping in which to compute the next initialized tick
    /// @param tick The starting tick
    /// @param tickSpacing The spacing between usable ticks
    /// @param lte Whether to search for the next initialized tick to the left (less than or equal to the starting tick)
    /// @return next The next initialized or uninitialized tick up to 256 ticks away from the current tick
    /// @return initialized Whether the next tick is initialized, as the function only searches within up to 256 ticks
    function nextInitializedTickWithinOneWord( // 函数声明
        mapping(int16 => uint256) storage self, // 变量声明
        int24 tick, // 语句
        int24 tickSpacing, // 语句
        bool lte // 变量声明
    ) internal view returns (int24 next, bool initialized) { // 开始块
        int24 compressed = tick / tickSpacing; // 赋值或声明
        if (tick < 0 && tick % tickSpacing != 0) compressed--; // round towards negative infinity

        if (lte) { // 开始块
            (int16 wordPos, uint8 bitPos) = position(compressed); // 赋值或声明
            // all the 1s at or to the right of the current bitPos
            uint256 mask = (1 << bitPos) - 1 + (1 << bitPos); // 赋值或声明
            uint256 masked = self[wordPos] & mask; // 赋值或声明

            // if there are no initialized ticks to the right of or at the current tick, return rightmost in the word
            initialized = masked != 0; // 赋值或声明
            // overflow/underflow is possible, but prevented externally by limiting both tickSpacing and tick
            next = initialized // 赋值或声明
                ? (compressed - int24(bitPos - BitMath.mostSignificantBit(masked))) * tickSpacing // 语句
                : (compressed - int24(bitPos)) * tickSpacing; // 语句
        } else { // 结束块
            // start from the word of the next tick, since the current tick state doesn't matter
            (int16 wordPos, uint8 bitPos) = position(compressed + 1); // 赋值或声明
            // all the 1s at or to the left of the bitPos
            uint256 mask = ~((1 << bitPos) - 1); // 赋值或声明
            uint256 masked = self[wordPos] & mask; // 赋值或声明

            // if there are no initialized ticks to the left of the current tick, return leftmost in the word
            initialized = masked != 0; // 赋值或声明
            // overflow/underflow is possible, but prevented externally by limiting both tickSpacing and tick
            next = initialized // 赋值或声明
                ? (compressed + 1 + int24(BitMath.leastSignificantBit(masked) - bitPos)) * tickSpacing // 语句
                : (compressed + 1 + int24(type(uint8).max - bitPos)) * tickSpacing; // 语句
        } // 结束块
    } // 结束块
} // 结束块

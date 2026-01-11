// SPDX-License-Identifier: BUSL-1.1
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

/// @title Oracle
/// @notice Provides price and liquidity data useful for a wide variety of system designs
/// @dev Instances of stored oracle data, "observations", are collected in the oracle array
/// Every pool is initialized with an oracle array length of 1. Anyone can pay the SSTOREs to increase the
/// maximum length of the oracle array. New slots will be added when the array is fully populated.
/// Observations are overwritten when the full length of the oracle array is populated.
/// The most recent observation is available, independent of the length of the oracle array, by passing 0 to observe()
library Oracle { // 开始块
    struct Observation { // 开始块
        // the block timestamp of the observation
        uint32 blockTimestamp; // 语句
        // the tick accumulator, i.e. tick * time elapsed since the pool was first initialized
        int56 tickCumulative; // 语句
        // the seconds per liquidity, i.e. seconds elapsed / max(1, liquidity) since the pool was first initialized
        uint160 secondsPerLiquidityCumulativeX128; // 语句
        // whether or not the observation is initialized
        bool initialized; // 变量声明
    } // 结束块

    /// @notice Transforms a previous observation into a new observation, given the passage of time and the current tick and liquidity values
    /// @dev blockTimestamp _must_ be chronologically equal to or greater than last.blockTimestamp, safe for 0 or 1 overflows
    /// @param last The specified observation to be transformed
    /// @param blockTimestamp The timestamp of the new observation
    /// @param tick The active tick at the time of the new observation
    /// @param liquidity The total in-range liquidity at the time of the new observation
    /// @return Observation The newly populated observation
    function transform( // 函数声明
        Observation memory last, // 语句
        uint32 blockTimestamp, // 语句
        int24 tick, // 语句
        uint128 liquidity // 语句
    ) private pure returns (Observation memory) { // 开始块
        uint32 delta = blockTimestamp - last.blockTimestamp; // 赋值或声明
        return // 返回语句
            Observation({ // 开始块
                blockTimestamp: blockTimestamp, // 语句
                tickCumulative: last.tickCumulative + int56(tick) * delta, // 语句
                secondsPerLiquidityCumulativeX128: last.secondsPerLiquidityCumulativeX128 + // 语句
                    ((uint160(delta) << 128) / (liquidity > 0 ? liquidity : 1)), // 语句
                initialized: true // 语句
            }); // 结束块
    } // 结束块

    /// @notice Initialize the oracle array by writing the first slot. Called once for the lifecycle of the observations array
    /// @param self The stored oracle array
    /// @param time The time of the oracle initialization, via block.timestamp truncated to uint32
    /// @return cardinality The number of populated elements in the oracle array
    /// @return cardinalityNext The new length of the oracle array, independent of population
    function initialize(Observation[65535] storage self, uint32 time) // 函数声明
        internal // 语句
        returns (uint16 cardinality, uint16 cardinalityNext) // 语句
    { // 开始块
        self[0] = Observation({ // 开始块
            blockTimestamp: time, // 语句
            tickCumulative: 0, // 语句
            secondsPerLiquidityCumulativeX128: 0, // 语句
            initialized: true // 语句
        }); // 结束块
        return (1, 1); // 返回语句
    } // 结束块

    /// @notice Writes an oracle observation to the array
    /// @dev Writable at most once per block. Index represents the most recently written element. cardinality and index must be tracked externally.
    /// If the index is at the end of the allowable array length (according to cardinality), and the next cardinality
    /// is greater than the current one, cardinality may be increased. This restriction is created to preserve ordering.
    /// @param self The stored oracle array
    /// @param index The index of the observation that was most recently written to the observations array
    /// @param blockTimestamp The timestamp of the new observation
    /// @param tick The active tick at the time of the new observation
    /// @param liquidity The total in-range liquidity at the time of the new observation
    /// @param cardinality The number of populated elements in the oracle array
    /// @param cardinalityNext The new length of the oracle array, independent of population
    /// @return indexUpdated The new index of the most recently written element in the oracle array
    /// @return cardinalityUpdated The new cardinality of the oracle array
    function write( // 函数声明
        Observation[65535] storage self, // 语句
        uint16 index, // 语句
        uint32 blockTimestamp, // 语句
        int24 tick, // 语句
        uint128 liquidity, // 语句
        uint16 cardinality, // 语句
        uint16 cardinalityNext // 语句
    ) internal returns (uint16 indexUpdated, uint16 cardinalityUpdated) { // 开始块
        Observation memory last = self[index]; // 赋值或声明

        // early return if we've already written an observation this block
        if (last.blockTimestamp == blockTimestamp) return (index, cardinality); // if 分支

        // if the conditions are right, we can bump the cardinality
        if (cardinalityNext > cardinality && index == (cardinality - 1)) { // 开始块
            cardinalityUpdated = cardinalityNext; // 赋值或声明
        } else { // 结束块
            cardinalityUpdated = cardinality; // 赋值或声明
        } // 结束块

        indexUpdated = (index + 1) % cardinalityUpdated; // 赋值或声明
        self[indexUpdated] = transform(last, blockTimestamp, tick, liquidity); // 赋值或声明
    } // 结束块

    /// @notice Prepares the oracle array to store up to `next` observations
    /// @param self The stored oracle array
    /// @param current The current next cardinality of the oracle array
    /// @param next The proposed next cardinality which will be populated in the oracle array
    /// @return next The next cardinality which will be populated in the oracle array
    function grow( // 函数声明
        Observation[65535] storage self, // 语句
        uint16 current, // 语句
        uint16 next // 语句
    ) internal returns (uint16) { // 开始块
        require(current > 0, 'I'); // require 条件
        // no-op if the passed next value isn't greater than the current next value
        if (next <= current) return current; // if 分支
        // store in each slot to prevent fresh SSTOREs in swaps
        // this data will not be used because the initialized boolean is still false
        for (uint16 i = current; i < next; i++) self[i].blockTimestamp = 1; // for 循环
        return next; // 返回语句
    } // 结束块

    /// @notice comparator for 32-bit timestamps
    /// @dev safe for 0 or 1 overflows, a and b _must_ be chronologically before or equal to time
    /// @param time A timestamp truncated to 32 bits
    /// @param a A comparison timestamp from which to determine the relative position of `time`
    /// @param b From which to determine the relative position of `time`
    /// @return bool Whether `a` is chronologically <= `b`
    function lte( // 函数声明
        uint32 time, // 语句
        uint32 a, // 语句
        uint32 b // 语句
    ) private pure returns (bool) { // 开始块
        // if there hasn't been overflow, no need to adjust
        if (a <= time && b <= time) return a <= b; // if 分支

        uint256 aAdjusted = a > time ? a : a + 2**32; // 赋值或声明
        uint256 bAdjusted = b > time ? b : b + 2**32; // 赋值或声明

        return aAdjusted <= bAdjusted; // 返回语句
    } // 结束块

    /// @notice Fetches the observations beforeOrAt and atOrAfter a target, i.e. where [beforeOrAt, atOrAfter] is satisfied.
    /// The result may be the same observation, or adjacent observations.
    /// @dev The answer must be contained in the array, used when the target is located within the stored observation
    /// boundaries: older than the most recent observation and younger, or the same age as, the oldest observation
    /// @param self The stored oracle array
    /// @param time The current block.timestamp
    /// @param target The timestamp at which the reserved observation should be for
    /// @param index The index of the observation that was most recently written to the observations array
    /// @param cardinality The number of populated elements in the oracle array
    /// @return beforeOrAt The observation recorded before, or at, the target
    /// @return atOrAfter The observation recorded at, or after, the target
    function binarySearch( // 函数声明
        Observation[65535] storage self, // 语句
        uint32 time, // 语句
        uint32 target, // 语句
        uint16 index, // 语句
        uint16 cardinality // 语句
    ) private view returns (Observation memory beforeOrAt, Observation memory atOrAfter) { // 开始块
        uint256 l = (index + 1) % cardinality; // oldest observation
        uint256 r = l + cardinality - 1; // newest observation
        uint256 i; // 语句
        while (true) { // 开始块
            i = (l + r) / 2; // 赋值或声明

            beforeOrAt = self[i % cardinality]; // 赋值或声明

            // we've landed on an uninitialized tick, keep searching higher (more recently)
            if (!beforeOrAt.initialized) { // 开始块
                l = i + 1; // 赋值或声明
                continue; // 语句
            } // 结束块

            atOrAfter = self[(i + 1) % cardinality]; // 赋值或声明

            bool targetAtOrAfter = lte(time, beforeOrAt.blockTimestamp, target); // 变量声明

            // check if we've found the answer!
            if (targetAtOrAfter && lte(time, target, atOrAfter.blockTimestamp)) break; // if 分支

            if (!targetAtOrAfter) r = i - 1; // if 分支
            else l = i + 1; // else 分支
        } // 结束块
    } // 结束块

    /// @notice Fetches the observations beforeOrAt and atOrAfter a given target, i.e. where [beforeOrAt, atOrAfter] is satisfied
    /// @dev Assumes there is at least 1 initialized observation.
    /// Used by observeSingle() to compute the counterfactual accumulator values as of a given block timestamp.
    /// @param self The stored oracle array
    /// @param time The current block.timestamp
    /// @param target The timestamp at which the reserved observation should be for
    /// @param tick The active tick at the time of the returned or simulated observation
    /// @param index The index of the observation that was most recently written to the observations array
    /// @param liquidity The total pool liquidity at the time of the call
    /// @param cardinality The number of populated elements in the oracle array
    /// @return beforeOrAt The observation which occurred at, or before, the given timestamp
    /// @return atOrAfter The observation which occurred at, or after, the given timestamp
    function getSurroundingObservations( // 函数声明
        Observation[65535] storage self, // 语句
        uint32 time, // 语句
        uint32 target, // 语句
        int24 tick, // 语句
        uint16 index, // 语句
        uint128 liquidity, // 语句
        uint16 cardinality // 语句
    ) private view returns (Observation memory beforeOrAt, Observation memory atOrAfter) { // 开始块
        // optimistically set before to the newest observation
        beforeOrAt = self[index]; // 赋值或声明

        // if the target is chronologically at or after the newest observation, we can early return
        if (lte(time, beforeOrAt.blockTimestamp, target)) { // 开始块
            if (beforeOrAt.blockTimestamp == target) { // 开始块
                // if newest observation equals target, we're in the same block, so we can ignore atOrAfter
                return (beforeOrAt, atOrAfter); // 返回语句
            } else { // 结束块
                // otherwise, we need to transform
                return (beforeOrAt, transform(beforeOrAt, target, tick, liquidity)); // 返回语句
            } // 结束块
        } // 结束块

        // now, set before to the oldest observation
        beforeOrAt = self[(index + 1) % cardinality]; // 赋值或声明
        if (!beforeOrAt.initialized) beforeOrAt = self[0]; // if 分支

        // ensure that the target is chronologically at or after the oldest observation
        require(lte(time, beforeOrAt.blockTimestamp, target), 'OLD'); // require 条件

        // if we've reached this point, we have to binary search
        return binarySearch(self, time, target, index, cardinality); // 返回语句
    } // 结束块

    /// @dev Reverts if an observation at or before the desired observation timestamp does not exist.
    /// 0 may be passed as `secondsAgo' to return the current cumulative values.
    /// If called with a timestamp falling between two observations, returns the counterfactual accumulator values
    /// at exactly the timestamp between the two observations.
    /// @param self The stored oracle array
    /// @param time The current block timestamp
    /// @param secondsAgo The amount of time to look back, in seconds, at which point to return an observation
    /// @param tick The current tick
    /// @param index The index of the observation that was most recently written to the observations array
    /// @param liquidity The current in-range pool liquidity
    /// @param cardinality The number of populated elements in the oracle array
    /// @return tickCumulative The tick * time elapsed since the pool was first initialized, as of `secondsAgo`
    /// @return secondsPerLiquidityCumulativeX128 The time elapsed / max(1, liquidity) since the pool was first initialized, as of `secondsAgo`
    function observeSingle( // 函数声明
        Observation[65535] storage self, // 语句
        uint32 time, // 语句
        uint32 secondsAgo, // 语句
        int24 tick, // 语句
        uint16 index, // 语句
        uint128 liquidity, // 语句
        uint16 cardinality // 语句
    ) internal view returns (int56 tickCumulative, uint160 secondsPerLiquidityCumulativeX128) { // 开始块
        if (secondsAgo == 0) { // 开始块
            Observation memory last = self[index]; // 赋值或声明
            if (last.blockTimestamp != time) last = transform(last, time, tick, liquidity); // if 分支
            return (last.tickCumulative, last.secondsPerLiquidityCumulativeX128); // 返回语句
        } // 结束块

        uint32 target = time - secondsAgo; // 赋值或声明

        (Observation memory beforeOrAt, Observation memory atOrAfter) = // 赋值或声明
            getSurroundingObservations(self, time, target, tick, index, liquidity, cardinality); // 语句

        if (target == beforeOrAt.blockTimestamp) { // 开始块
            // we're at the left boundary
            return (beforeOrAt.tickCumulative, beforeOrAt.secondsPerLiquidityCumulativeX128); // 返回语句
        } else if (target == atOrAfter.blockTimestamp) { // 结束块
            // we're at the right boundary
            return (atOrAfter.tickCumulative, atOrAfter.secondsPerLiquidityCumulativeX128); // 返回语句
        } else { // 结束块
            // we're in the middle
            uint32 observationTimeDelta = atOrAfter.blockTimestamp - beforeOrAt.blockTimestamp; // 赋值或声明
            uint32 targetDelta = target - beforeOrAt.blockTimestamp; // 赋值或声明
            return ( // 返回语句
                beforeOrAt.tickCumulative + // 语句
                    ((atOrAfter.tickCumulative - beforeOrAt.tickCumulative) / observationTimeDelta) * // 语句
                    targetDelta, // 语句
                beforeOrAt.secondsPerLiquidityCumulativeX128 + // 语句
                    uint160( // 语句
                        (uint256( // 语句
                            atOrAfter.secondsPerLiquidityCumulativeX128 - beforeOrAt.secondsPerLiquidityCumulativeX128 // 语句
                        ) * targetDelta) / observationTimeDelta // 语句
                    ) // 语句
            ); // 语句
        } // 结束块
    } // 结束块

    /// @notice Returns the accumulator values as of each time seconds ago from the given time in the array of `secondsAgos`
    /// @dev Reverts if `secondsAgos` > oldest observation
    /// @param self The stored oracle array
    /// @param time The current block.timestamp
    /// @param secondsAgos Each amount of time to look back, in seconds, at which point to return an observation
    /// @param tick The current tick
    /// @param index The index of the observation that was most recently written to the observations array
    /// @param liquidity The current in-range pool liquidity
    /// @param cardinality The number of populated elements in the oracle array
    /// @return tickCumulatives The tick * time elapsed since the pool was first initialized, as of each `secondsAgo`
    /// @return secondsPerLiquidityCumulativeX128s The cumulative seconds / max(1, liquidity) since the pool was first initialized, as of each `secondsAgo`
    function observe( // 函数声明
        Observation[65535] storage self, // 语句
        uint32 time, // 语句
        uint32[] memory secondsAgos, // 语句
        int24 tick, // 语句
        uint16 index, // 语句
        uint128 liquidity, // 语句
        uint16 cardinality // 语句
    ) internal view returns (int56[] memory tickCumulatives, uint160[] memory secondsPerLiquidityCumulativeX128s) { // 开始块
        require(cardinality > 0, 'I'); // require 条件

        tickCumulatives = new int56[](secondsAgos.length); // 赋值或声明
        secondsPerLiquidityCumulativeX128s = new uint160[](secondsAgos.length); // 赋值或声明
        for (uint256 i = 0; i < secondsAgos.length; i++) { // 开始块
            (tickCumulatives[i], secondsPerLiquidityCumulativeX128s[i]) = observeSingle( // 赋值或声明
                self, // 语句
                time, // 语句
                secondsAgos[i], // 语句
                tick, // 语句
                index, // 语句
                liquidity, // 语句
                cardinality // 语句
            ); // 语句
        } // 结束块
    } // 结束块
} // 结束块

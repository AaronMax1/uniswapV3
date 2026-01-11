// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

import '../../core/libraries/FullMath.sol'; // 导入依赖
import '../../core/libraries/TickMath.sol'; // 导入依赖
import '../../core/interfaces/IUniswapV3Pool.sol'; // 导入依赖

/// @title Oracle library
/// @notice Provides functions to integrate with V3 pool oracle
library OracleLibrary { // 开始块
    /// @notice Calculates time-weighted means of tick and liquidity for a given Uniswap V3 pool
    /// @param pool Address of the pool that we want to observe
    /// @param secondsAgo Number of seconds in the past from which to calculate the time-weighted means
    /// @return arithmeticMeanTick The arithmetic mean tick from (block.timestamp - secondsAgo) to block.timestamp
    /// @return harmonicMeanLiquidity The harmonic mean liquidity from (block.timestamp - secondsAgo) to block.timestamp
    function consult(address pool, uint32 secondsAgo) // 函数声明
        internal // 语句
        view // 语句
        returns (int24 arithmeticMeanTick, uint128 harmonicMeanLiquidity) // 语句
    { // 开始块
        require(secondsAgo != 0, 'BP'); // require 条件

        uint32[] memory secondsAgos = new uint32[](2); // 赋值或声明
        secondsAgos[0] = secondsAgo; // 赋值或声明
        secondsAgos[1] = 0; // 赋值或声明

        (int56[] memory tickCumulatives, uint160[] memory secondsPerLiquidityCumulativeX128s) = // 赋值或声明
            IUniswapV3Pool(pool).observe(secondsAgos); // 语句

        int56 tickCumulativesDelta = tickCumulatives[1] - tickCumulatives[0]; // 赋值或声明
        uint160 secondsPerLiquidityCumulativesDelta = // 赋值或声明
            secondsPerLiquidityCumulativeX128s[1] - secondsPerLiquidityCumulativeX128s[0]; // 语句

        arithmeticMeanTick = int24(tickCumulativesDelta / secondsAgo); // 赋值或声明
        // Always round to negative infinity
        if (tickCumulativesDelta < 0 && (tickCumulativesDelta % secondsAgo != 0)) arithmeticMeanTick--; // if 分支

        // We are multiplying here instead of shifting to ensure that harmonicMeanLiquidity doesn't overflow uint128
        uint192 secondsAgoX160 = uint192(secondsAgo) * type(uint160).max; // 赋值或声明
        harmonicMeanLiquidity = uint128(secondsAgoX160 / (uint192(secondsPerLiquidityCumulativesDelta) << 32)); // 赋值或声明
    } // 结束块

    /// @notice Given a tick and a token amount, calculates the amount of token received in exchange
    /// @param tick Tick value used to calculate the quote
    /// @param baseAmount Amount of token to be converted
    /// @param baseToken Address of an ERC20 token contract used as the baseAmount denomination
    /// @param quoteToken Address of an ERC20 token contract used as the quoteAmount denomination
    /// @return quoteAmount Amount of quoteToken received for baseAmount of baseToken
    function getQuoteAtTick( // 函数声明
        int24 tick, // 语句
        uint128 baseAmount, // 语句
        address baseToken, // 变量声明
        address quoteToken // 变量声明
    ) internal pure returns (uint256 quoteAmount) { // 开始块
        uint160 sqrtRatioX96 = TickMath.getSqrtRatioAtTick(tick); // 赋值或声明

        // Calculate quoteAmount with better precision if it doesn't overflow when multiplied by itself
        if (sqrtRatioX96 <= type(uint128).max) { // 开始块
            uint256 ratioX192 = uint256(sqrtRatioX96) * sqrtRatioX96; // 赋值或声明
            quoteAmount = baseToken < quoteToken // 赋值或声明
                ? FullMath.mulDiv(ratioX192, baseAmount, 1 << 192) // 语句
                : FullMath.mulDiv(1 << 192, baseAmount, ratioX192); // 语句
        } else { // 结束块
            uint256 ratioX128 = FullMath.mulDiv(sqrtRatioX96, sqrtRatioX96, 1 << 64); // 赋值或声明
            quoteAmount = baseToken < quoteToken // 赋值或声明
                ? FullMath.mulDiv(ratioX128, baseAmount, 1 << 128) // 语句
                : FullMath.mulDiv(1 << 128, baseAmount, ratioX128); // 语句
        } // 结束块
    } // 结束块

    /// @notice Given a pool, it returns the number of seconds ago of the oldest stored observation
    /// @param pool Address of Uniswap V3 pool that we want to observe
    /// @return secondsAgo The number of seconds ago of the oldest observation stored for the pool
    function getOldestObservationSecondsAgo(address pool) internal view returns (uint32 secondsAgo) { // 开始块
        (, , uint16 observationIndex, uint16 observationCardinality, , , ) = IUniswapV3Pool(pool).slot0(); // 赋值或声明
        require(observationCardinality > 0, 'NI'); // require 条件

        (uint32 observationTimestamp, , , bool initialized) = // 赋值或声明
            IUniswapV3Pool(pool).observations((observationIndex + 1) % observationCardinality); // 语句

        // The next index might not be initialized if the cardinality is in the process of increasing
        // In this case the oldest observation is always in index 0
        if (!initialized) { // 开始块
            (observationTimestamp, , , ) = IUniswapV3Pool(pool).observations(0); // 赋值或声明
        } // 结束块

        secondsAgo = uint32(block.timestamp) - observationTimestamp; // 赋值或声明
    } // 结束块

    /// @notice Given a pool, it returns the tick value as of the start of the current block
    /// @param pool Address of Uniswap V3 pool
    /// @return The tick that the pool was in at the start of the current block
    function getBlockStartingTickAndLiquidity(address pool) internal view returns (int24, uint128) { // 开始块
        (, int24 tick, uint16 observationIndex, uint16 observationCardinality, , , ) = IUniswapV3Pool(pool).slot0(); // 赋值或声明

        // 2 observations are needed to reliably calculate the block starting tick
        require(observationCardinality > 1, 'NEO'); // require 条件

        // If the latest observation occurred in the past, then no tick-changing trades have happened in this block
        // therefore the tick in `slot0` is the same as at the beginning of the current block.
        // We don't need to check if this observation is initialized - it is guaranteed to be.
        (uint32 observationTimestamp, int56 tickCumulative, uint160 secondsPerLiquidityCumulativeX128, ) = // 赋值或声明
            IUniswapV3Pool(pool).observations(observationIndex); // 语句
        if (observationTimestamp != uint32(block.timestamp)) { // 开始块
            return (tick, IUniswapV3Pool(pool).liquidity()); // 返回语句
        } // 结束块

        uint256 prevIndex = (uint256(observationIndex) + observationCardinality - 1) % observationCardinality; // 赋值或声明
        ( // 语句
            uint32 prevObservationTimestamp, // 语句
            int56 prevTickCumulative, // 语句
            uint160 prevSecondsPerLiquidityCumulativeX128, // 语句
            bool prevInitialized // 变量声明
        ) = IUniswapV3Pool(pool).observations(prevIndex); // 赋值或声明

        require(prevInitialized, 'ONI'); // require 条件

        uint32 delta = observationTimestamp - prevObservationTimestamp; // 赋值或声明
        tick = int24((tickCumulative - prevTickCumulative) / delta); // 赋值或声明
        uint128 liquidity = // 赋值或声明
            uint128( // 语句
                (uint192(delta) * type(uint160).max) / // 语句
                    (uint192(secondsPerLiquidityCumulativeX128 - prevSecondsPerLiquidityCumulativeX128) << 32) // 语句
            ); // 语句
        return (tick, liquidity); // 返回语句
    } // 结束块

    /// @notice Information for calculating a weighted arithmetic mean tick
    struct WeightedTickData { // 开始块
        int24 tick; // 语句
        uint128 weight; // 语句
    } // 结束块

    /// @notice Given an array of ticks and weights, calculates the weighted arithmetic mean tick
    /// @param weightedTickData An array of ticks and weights
    /// @return weightedArithmeticMeanTick The weighted arithmetic mean tick
    /// @dev Each entry of `weightedTickData` should represents ticks from pools with the same underlying pool tokens. If they do not,
    /// extreme care must be taken to ensure that ticks are comparable (including decimal differences).
    /// @dev Note that the weighted arithmetic mean tick corresponds to the weighted geometric mean price.
    function getWeightedArithmeticMeanTick(WeightedTickData[] memory weightedTickData) // 函数声明
        internal // 语句
        pure // 语句
        returns (int24 weightedArithmeticMeanTick) // 语句
    { // 开始块
        // Accumulates the sum of products between each tick and its weight
        int256 numerator; // 语句

        // Accumulates the sum of the weights
        uint256 denominator; // 语句

        // Products fit in 152 bits, so it would take an array of length ~2**104 to overflow this logic
        for (uint256 i; i < weightedTickData.length; i++) { // 开始块
            numerator += weightedTickData[i].tick * int256(weightedTickData[i].weight); // 赋值或声明
            denominator += weightedTickData[i].weight; // 赋值或声明
        } // 结束块

        weightedArithmeticMeanTick = int24(numerator / int256(denominator)); // 赋值或声明
        // Always round to negative infinity
        if (numerator < 0 && (numerator % int256(denominator) != 0)) weightedArithmeticMeanTick--; // if 分支
    } // 结束块

    /// @notice Returns the "synthetic" tick which represents the price of the first entry in `tokens` in terms of the last
    /// @dev Useful for calculating relative prices along routes.
    /// @dev There must be one tick for each pairwise set of tokens.
    /// @param tokens The token contract addresses
    /// @param ticks The ticks, representing the price of each token pair in `tokens`
    /// @return syntheticTick The synthetic tick, representing the relative price of the outermost tokens in `tokens`
    function getChainedPrice(address[] memory tokens, int24[] memory ticks) // 函数声明
        internal // 语句
        pure // 语句
        returns (int256 syntheticTick) // 语句
    { // 开始块
        require(tokens.length - 1 == ticks.length, 'DL'); // require 条件
        for (uint256 i = 1; i <= ticks.length; i++) { // 开始块
            // check the tokens for address sort order, then accumulate the
            // ticks into the running synthetic tick, ensuring that intermediate tokens "cancel out"
            tokens[i - 1] < tokens[i] ? syntheticTick += ticks[i - 1] : syntheticTick -= ticks[i - 1]; // 赋值或声明
        } // 结束块
    } // 结束块
} // 结束块

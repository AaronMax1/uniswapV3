// SPDX-License-Identifier: BUSL-1.1
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

import './LowGasSafeMath.sol'; // 导入依赖
import './SafeCast.sol'; // 导入依赖

import './FullMath.sol'; // 导入依赖
import './UnsafeMath.sol'; // 导入依赖
import './FixedPoint96.sol'; // 导入依赖

/// @title Functions based on Q64.96 sqrt price and liquidity
/// @notice Contains the math that uses square root of price as a Q64.96 and liquidity to compute deltas
library SqrtPriceMath { // 开始块
    using LowGasSafeMath for uint256; // using 指令
    using SafeCast for uint256; // using 指令

    /// @notice Gets the next sqrt price given a delta of token0
    /// @dev Always rounds up, because in the exact output case (increasing price) we need to move the price at least
    /// far enough to get the desired output amount, and in the exact input case (decreasing price) we need to move the
    /// price less in order to not send too much output.
    /// The most precise formula for this is liquidity * sqrtPX96 / (liquidity +- amount * sqrtPX96),
    /// if this is impossible because of overflow, we calculate liquidity / (liquidity / sqrtPX96 +- amount).
    /// @param sqrtPX96 The starting price, i.e. before accounting for the token0 delta
    /// @param liquidity The amount of usable liquidity
    /// @param amount How much of token0 to add or remove from virtual reserves
    /// @param add Whether to add or remove the amount of token0
    /// @return The price after adding or removing amount, depending on add
    function getNextSqrtPriceFromAmount0RoundingUp( // 函数声明
        uint160 sqrtPX96, // 语句
        uint128 liquidity, // 语句
        uint256 amount, // 语句
        bool add // 变量声明
    ) internal pure returns (uint160) { // 开始块
        // we short circuit amount == 0 because the result is otherwise not guaranteed to equal the input price
        if (amount == 0) return sqrtPX96; // if 分支
        uint256 numerator1 = uint256(liquidity) << FixedPoint96.RESOLUTION; // 赋值或声明

        if (add) { // 开始块
            uint256 product; // 语句
            if ((product = amount * sqrtPX96) / amount == sqrtPX96) { // 开始块
                uint256 denominator = numerator1 + product; // 赋值或声明
                if (denominator >= numerator1) // if 分支
                    // always fits in 160 bits
                    return uint160(FullMath.mulDivRoundingUp(numerator1, sqrtPX96, denominator)); // 返回语句
            } // 结束块

            return uint160(UnsafeMath.divRoundingUp(numerator1, (numerator1 / sqrtPX96).add(amount))); // 返回语句
        } else { // 结束块
            uint256 product; // 语句
            // if the product overflows, we know the denominator underflows
            // in addition, we must check that the denominator does not underflow
            require((product = amount * sqrtPX96) / amount == sqrtPX96 && numerator1 > product); // require 条件
            uint256 denominator = numerator1 - product; // 赋值或声明
            return FullMath.mulDivRoundingUp(numerator1, sqrtPX96, denominator).toUint160(); // 返回语句
        } // 结束块
    } // 结束块

    /// @notice Gets the next sqrt price given a delta of token1
    /// @dev Always rounds down, because in the exact output case (decreasing price) we need to move the price at least
    /// far enough to get the desired output amount, and in the exact input case (increasing price) we need to move the
    /// price less in order to not send too much output.
    /// The formula we compute is within <1 wei of the lossless version: sqrtPX96 +- amount / liquidity
    /// @param sqrtPX96 The starting price, i.e., before accounting for the token1 delta
    /// @param liquidity The amount of usable liquidity
    /// @param amount How much of token1 to add, or remove, from virtual reserves
    /// @param add Whether to add, or remove, the amount of token1
    /// @return The price after adding or removing `amount`
    function getNextSqrtPriceFromAmount1RoundingDown( // 函数声明
        uint160 sqrtPX96, // 语句
        uint128 liquidity, // 语句
        uint256 amount, // 语句
        bool add // 变量声明
    ) internal pure returns (uint160) { // 开始块
        // if we're adding (subtracting), rounding down requires rounding the quotient down (up)
        // in both cases, avoid a mulDiv for most inputs
        if (add) { // 开始块
            uint256 quotient = // 赋值或声明
                ( // 语句
                    amount <= type(uint160).max // 赋值或声明
                        ? (amount << FixedPoint96.RESOLUTION) / liquidity // 语句
                        : FullMath.mulDiv(amount, FixedPoint96.Q96, liquidity) // 语句
                ); // 语句

            return uint256(sqrtPX96).add(quotient).toUint160(); // 返回语句
        } else { // 结束块
            uint256 quotient = // 赋值或声明
                ( // 语句
                    amount <= type(uint160).max // 赋值或声明
                        ? UnsafeMath.divRoundingUp(amount << FixedPoint96.RESOLUTION, liquidity) // 语句
                        : FullMath.mulDivRoundingUp(amount, FixedPoint96.Q96, liquidity) // 语句
                ); // 语句

            require(sqrtPX96 > quotient); // require 条件
            // always fits 160 bits
            return uint160(sqrtPX96 - quotient); // 返回语句
        } // 结束块
    } // 结束块

    /// @notice Gets the next sqrt price given an input amount of token0 or token1
    /// @dev Throws if price or liquidity are 0, or if the next price is out of bounds
    /// @param sqrtPX96 The starting price, i.e., before accounting for the input amount
    /// @param liquidity The amount of usable liquidity
    /// @param amountIn How much of token0, or token1, is being swapped in
    /// @param zeroForOne Whether the amount in is token0 or token1
    /// @return sqrtQX96 The price after adding the input amount to token0 or token1
    function getNextSqrtPriceFromInput( // 函数声明
        uint160 sqrtPX96, // 语句
        uint128 liquidity, // 语句
        uint256 amountIn, // 语句
        bool zeroForOne // 变量声明
    ) internal pure returns (uint160 sqrtQX96) { // 开始块
        require(sqrtPX96 > 0); // require 条件
        require(liquidity > 0); // require 条件

        // round to make sure that we don't pass the target price
        return // 返回语句
            zeroForOne // 语句
                ? getNextSqrtPriceFromAmount0RoundingUp(sqrtPX96, liquidity, amountIn, true) // 语句
                : getNextSqrtPriceFromAmount1RoundingDown(sqrtPX96, liquidity, amountIn, true); // 语句
    } // 结束块

    /// @notice Gets the next sqrt price given an output amount of token0 or token1
    /// @dev Throws if price or liquidity are 0 or the next price is out of bounds
    /// @param sqrtPX96 The starting price before accounting for the output amount
    /// @param liquidity The amount of usable liquidity
    /// @param amountOut How much of token0, or token1, is being swapped out
    /// @param zeroForOne Whether the amount out is token0 or token1
    /// @return sqrtQX96 The price after removing the output amount of token0 or token1
    function getNextSqrtPriceFromOutput( // 函数声明
        uint160 sqrtPX96, // 语句
        uint128 liquidity, // 语句
        uint256 amountOut, // 语句
        bool zeroForOne // 变量声明
    ) internal pure returns (uint160 sqrtQX96) { // 开始块
        require(sqrtPX96 > 0); // require 条件
        require(liquidity > 0); // require 条件

        // round to make sure that we pass the target price
        return // 返回语句
            zeroForOne // 语句
                ? getNextSqrtPriceFromAmount1RoundingDown(sqrtPX96, liquidity, amountOut, false) // 语句
                : getNextSqrtPriceFromAmount0RoundingUp(sqrtPX96, liquidity, amountOut, false); // 语句
    } // 结束块

    /// @notice Gets the amount0 delta between two prices
    /// @dev Calculates liquidity / sqrt(lower) - liquidity / sqrt(upper),
    /// i.e. liquidity * (sqrt(upper) - sqrt(lower)) / (sqrt(upper) * sqrt(lower))
    /// @param sqrtRatioAX96 A sqrt price
    /// @param sqrtRatioBX96 Another sqrt price
    /// @param liquidity The amount of usable liquidity
    /// @param roundUp Whether to round the amount up or down
    /// @return amount0 Amount of token0 required to cover a position of size liquidity between the two passed prices
    function getAmount0Delta( // 函数声明
        uint160 sqrtRatioAX96, // 语句
        uint160 sqrtRatioBX96, // 语句
        uint128 liquidity, // 语句
        bool roundUp // 变量声明
    ) internal pure returns (uint256 amount0) { // 开始块
        if (sqrtRatioAX96 > sqrtRatioBX96) (sqrtRatioAX96, sqrtRatioBX96) = (sqrtRatioBX96, sqrtRatioAX96); // if 分支

        uint256 numerator1 = uint256(liquidity) << FixedPoint96.RESOLUTION; // 赋值或声明
        uint256 numerator2 = sqrtRatioBX96 - sqrtRatioAX96; // 赋值或声明

        require(sqrtRatioAX96 > 0); // require 条件

        return // 返回语句
            roundUp // 语句
                ? UnsafeMath.divRoundingUp( // 语句
                    FullMath.mulDivRoundingUp(numerator1, numerator2, sqrtRatioBX96), // 语句
                    sqrtRatioAX96 // 语句
                ) // 语句
                : FullMath.mulDiv(numerator1, numerator2, sqrtRatioBX96) / sqrtRatioAX96; // 语句
    } // 结束块

    /// @notice Gets the amount1 delta between two prices
    /// @dev Calculates liquidity * (sqrt(upper) - sqrt(lower))
    /// @param sqrtRatioAX96 A sqrt price
    /// @param sqrtRatioBX96 Another sqrt price
    /// @param liquidity The amount of usable liquidity
    /// @param roundUp Whether to round the amount up, or down
    /// @return amount1 Amount of token1 required to cover a position of size liquidity between the two passed prices
    function getAmount1Delta( // 函数声明
        uint160 sqrtRatioAX96, // 语句
        uint160 sqrtRatioBX96, // 语句
        uint128 liquidity, // 语句
        bool roundUp // 变量声明
    ) internal pure returns (uint256 amount1) { // 开始块
        if (sqrtRatioAX96 > sqrtRatioBX96) (sqrtRatioAX96, sqrtRatioBX96) = (sqrtRatioBX96, sqrtRatioAX96); // if 分支

        return // 返回语句
            roundUp // 语句
                ? FullMath.mulDivRoundingUp(liquidity, sqrtRatioBX96 - sqrtRatioAX96, FixedPoint96.Q96) // 语句
                : FullMath.mulDiv(liquidity, sqrtRatioBX96 - sqrtRatioAX96, FixedPoint96.Q96); // 语句
    } // 结束块

    /// @notice Helper that gets signed token0 delta
    /// @param sqrtRatioAX96 A sqrt price
    /// @param sqrtRatioBX96 Another sqrt price
    /// @param liquidity The change in liquidity for which to compute the amount0 delta
    /// @return amount0 Amount of token0 corresponding to the passed liquidityDelta between the two prices
    function getAmount0Delta( // 函数声明
        uint160 sqrtRatioAX96, // 语句
        uint160 sqrtRatioBX96, // 语句
        int128 liquidity // 语句
    ) internal pure returns (int256 amount0) { // 开始块
        return // 返回语句
            liquidity < 0 // 语句
                ? -getAmount0Delta(sqrtRatioAX96, sqrtRatioBX96, uint128(-liquidity), false).toInt256() // 语句
                : getAmount0Delta(sqrtRatioAX96, sqrtRatioBX96, uint128(liquidity), true).toInt256(); // 语句
    } // 结束块

    /// @notice Helper that gets signed token1 delta
    /// @param sqrtRatioAX96 A sqrt price
    /// @param sqrtRatioBX96 Another sqrt price
    /// @param liquidity The change in liquidity for which to compute the amount1 delta
    /// @return amount1 Amount of token1 corresponding to the passed liquidityDelta between the two prices
    function getAmount1Delta( // 函数声明
        uint160 sqrtRatioAX96, // 语句
        uint160 sqrtRatioBX96, // 语句
        int128 liquidity // 语句
    ) internal pure returns (int256 amount1) { // 开始块
        return // 返回语句
            liquidity < 0 // 语句
                ? -getAmount1Delta(sqrtRatioAX96, sqrtRatioBX96, uint128(-liquidity), false).toInt256() // 语句
                : getAmount1Delta(sqrtRatioAX96, sqrtRatioBX96, uint128(liquidity), true).toInt256(); // 语句
    } // 结束块
} // 结束块

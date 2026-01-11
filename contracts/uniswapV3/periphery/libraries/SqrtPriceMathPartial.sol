// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

import '../../core/libraries/FullMath.sol'; // 导入依赖
import '../../core/libraries/UnsafeMath.sol'; // 导入依赖
import '../../core/libraries/FixedPoint96.sol'; // 导入依赖

/// @title Functions based on Q64.96 sqrt price and liquidity
/// @notice Exposes two functions from @uniswap/v3-core SqrtPriceMath
/// that use square root of price as a Q64.96 and liquidity to compute deltas
library SqrtPriceMathPartial { // 开始块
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
} // 结束块

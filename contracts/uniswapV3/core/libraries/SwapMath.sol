// SPDX-License-Identifier: BUSL-1.1
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

import './FullMath.sol'; // 导入依赖
import './SqrtPriceMath.sol'; // 导入依赖

/// @title Computes the result of a swap within ticks
/// @notice Contains methods for computing the result of a swap within a single tick price range, i.e., a single tick.
library SwapMath { // 开始块
    /// @notice Computes the result of swapping some amount in, or amount out, given the parameters of the swap
    /// @dev The fee, plus the amount in, will never exceed the amount remaining if the swap's `amountSpecified` is positive
    /// @param sqrtRatioCurrentX96 The current sqrt price of the pool
    /// @param sqrtRatioTargetX96 The price that cannot be exceeded, from which the direction of the swap is inferred
    /// @param liquidity The usable liquidity
    /// @param amountRemaining How much input or output amount is remaining to be swapped in/out
    /// @param feePips The fee taken from the input amount, expressed in hundredths of a bip
    /// @return sqrtRatioNextX96 The price after swapping the amount in/out, not to exceed the price target
    /// @return amountIn The amount to be swapped in, of either token0 or token1, based on the direction of the swap
    /// @return amountOut The amount to be received, of either token0 or token1, based on the direction of the swap
    /// @return feeAmount The amount of input that will be taken as a fee
    function computeSwapStep( // 函数声明
        uint160 sqrtRatioCurrentX96, // 语句
        uint160 sqrtRatioTargetX96, // 语句
        uint128 liquidity, // 语句
        int256 amountRemaining, // 语句
        uint24 feePips // 语句
    ) // 语句
        internal // 语句
        pure // 语句
        returns ( // 语句
            uint160 sqrtRatioNextX96, // 语句
            uint256 amountIn, // 语句
            uint256 amountOut, // 语句
            uint256 feeAmount // 语句
        ) // 语句
    { // 开始块
        bool zeroForOne = sqrtRatioCurrentX96 >= sqrtRatioTargetX96; // 变量声明
        bool exactIn = amountRemaining >= 0; // 变量声明

        if (exactIn) { // 开始块
            uint256 amountRemainingLessFee = FullMath.mulDiv(uint256(amountRemaining), 1e6 - feePips, 1e6); // 赋值或声明
            amountIn = zeroForOne // 赋值或声明
                ? SqrtPriceMath.getAmount0Delta(sqrtRatioTargetX96, sqrtRatioCurrentX96, liquidity, true) // 语句
                : SqrtPriceMath.getAmount1Delta(sqrtRatioCurrentX96, sqrtRatioTargetX96, liquidity, true); // 语句
            if (amountRemainingLessFee >= amountIn) sqrtRatioNextX96 = sqrtRatioTargetX96; // if 分支
            else // else 分支
                sqrtRatioNextX96 = SqrtPriceMath.getNextSqrtPriceFromInput( // 赋值或声明
                    sqrtRatioCurrentX96, // 语句
                    liquidity, // 语句
                    amountRemainingLessFee, // 语句
                    zeroForOne // 语句
                ); // 语句
        } else { // 结束块
            amountOut = zeroForOne // 赋值或声明
                ? SqrtPriceMath.getAmount1Delta(sqrtRatioTargetX96, sqrtRatioCurrentX96, liquidity, false) // 语句
                : SqrtPriceMath.getAmount0Delta(sqrtRatioCurrentX96, sqrtRatioTargetX96, liquidity, false); // 语句
            if (uint256(-amountRemaining) >= amountOut) sqrtRatioNextX96 = sqrtRatioTargetX96; // if 分支
            else // else 分支
                sqrtRatioNextX96 = SqrtPriceMath.getNextSqrtPriceFromOutput( // 赋值或声明
                    sqrtRatioCurrentX96, // 语句
                    liquidity, // 语句
                    uint256(-amountRemaining), // 语句
                    zeroForOne // 语句
                ); // 语句
        } // 结束块

        bool max = sqrtRatioTargetX96 == sqrtRatioNextX96; // 变量声明

        // get the input/output amounts
        if (zeroForOne) { // 开始块
            amountIn = max && exactIn // 赋值或声明
                ? amountIn // 语句
                : SqrtPriceMath.getAmount0Delta(sqrtRatioNextX96, sqrtRatioCurrentX96, liquidity, true); // 语句
            amountOut = max && !exactIn // 赋值或声明
                ? amountOut // 语句
                : SqrtPriceMath.getAmount1Delta(sqrtRatioNextX96, sqrtRatioCurrentX96, liquidity, false); // 语句
        } else { // 结束块
            amountIn = max && exactIn // 赋值或声明
                ? amountIn // 语句
                : SqrtPriceMath.getAmount1Delta(sqrtRatioCurrentX96, sqrtRatioNextX96, liquidity, true); // 语句
            amountOut = max && !exactIn // 赋值或声明
                ? amountOut // 语句
                : SqrtPriceMath.getAmount0Delta(sqrtRatioCurrentX96, sqrtRatioNextX96, liquidity, false); // 语句
        } // 结束块

        // cap the output amount to not exceed the remaining output amount
        if (!exactIn && amountOut > uint256(-amountRemaining)) { // 开始块
            amountOut = uint256(-amountRemaining); // 赋值或声明
        } // 结束块

        if (exactIn && sqrtRatioNextX96 != sqrtRatioTargetX96) { // 开始块
            // we didn't reach the target, so take the remainder of the maximum input as fee
            feeAmount = uint256(amountRemaining) - amountIn; // 赋值或声明
        } else { // 结束块
            feeAmount = FullMath.mulDivRoundingUp(amountIn, feePips, 1e6 - feePips); // 赋值或声明
        } // 结束块
    } // 结束块
} // 结束块

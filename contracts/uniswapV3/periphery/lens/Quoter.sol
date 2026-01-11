// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity =0.7.6; // 编译器版本声明
pragma abicoder v2; // 编译器版本声明

import '../../core/libraries/SafeCast.sol'; // 导入依赖
import '../../core/libraries/TickMath.sol'; // 导入依赖
import '../../core/interfaces/IUniswapV3Pool.sol'; // 导入依赖
import '../../core/interfaces/callback/IUniswapV3SwapCallback.sol'; // 导入依赖

import '../interfaces/IQuoter.sol'; // 导入依赖
import '../base/PeripheryImmutableState.sol'; // 导入依赖
import '../libraries/Path.sol'; // 导入依赖
import '../libraries/PoolAddress.sol'; // 导入依赖
import '../libraries/CallbackValidation.sol'; // 导入依赖

/// @title Provides quotes for swaps
/// @notice Allows getting the expected amount out or amount in for a given swap without executing the swap
/// @dev These functions are not gas efficient and should _not_ be called on chain. Instead, optimistically execute
/// the swap and check the amounts in the callback.
contract Quoter is IQuoter, IUniswapV3SwapCallback, PeripheryImmutableState { // 开始块
    using Path for bytes; // using 指令
    using SafeCast for uint256; // using 指令

    /// @dev Transient storage variable used to check a safety condition in exact output swaps.
    uint256 private amountOutCached; // 语句

    constructor(address _factory, address _WETH9) PeripheryImmutableState(_factory, _WETH9) {} // 构造函数声明

    function getPool( // 函数声明
        address tokenA, // 变量声明
        address tokenB, // 变量声明
        uint24 fee // 语句
    ) private view returns (IUniswapV3Pool) { // 开始块
        return IUniswapV3Pool(PoolAddress.computeAddress(factory, PoolAddress.getPoolKey(tokenA, tokenB, fee))); // 返回语句
    } // 结束块

    /// @inheritdoc IUniswapV3SwapCallback
    function uniswapV3SwapCallback( // 函数声明
        int256 amount0Delta, // 语句
        int256 amount1Delta, // 语句
        bytes memory path // 变量声明
    ) external view override { // 开始块
        require(amount0Delta > 0 || amount1Delta > 0); // swaps entirely within 0-liquidity regions are not supported
        (address tokenIn, address tokenOut, uint24 fee) = path.decodeFirstPool(); // 赋值或声明
        CallbackValidation.verifyCallback(factory, tokenIn, tokenOut, fee); // 语句

        (bool isExactInput, uint256 amountToPay, uint256 amountReceived) = // 赋值或声明
            amount0Delta > 0 // 语句
                ? (tokenIn < tokenOut, uint256(amount0Delta), uint256(-amount1Delta)) // 语句
                : (tokenOut < tokenIn, uint256(amount1Delta), uint256(-amount0Delta)); // 语句
        if (isExactInput) { // 开始块
            assembly { // 开始块
                let ptr := mload(0x40) // 赋值或声明
                mstore(ptr, amountReceived) // 语句
                revert(ptr, 32) // revert 语句
            } // 结束块
        } else { // 结束块
            // if the cache has been populated, ensure that the full output amount has been received
            if (amountOutCached != 0) require(amountReceived == amountOutCached); // if 分支
            assembly { // 开始块
                let ptr := mload(0x40) // 赋值或声明
                mstore(ptr, amountToPay) // 语句
                revert(ptr, 32) // revert 语句
            } // 结束块
        } // 结束块
    } // 结束块

    /// @dev Parses a revert reason that should contain the numeric quote
    function parseRevertReason(bytes memory reason) private pure returns (uint256) { // 开始块
        if (reason.length != 32) { // 开始块
            if (reason.length < 68) revert('Unexpected error'); // if 分支
            assembly { // 开始块
                reason := add(reason, 0x04) // 赋值或声明
            } // 结束块
            revert(abi.decode(reason, (string))); // revert 语句
        } // 结束块
        return abi.decode(reason, (uint256)); // 返回语句
    } // 结束块

    /// @inheritdoc IQuoter
    function quoteExactInputSingle( // 函数声明
        address tokenIn, // 变量声明
        address tokenOut, // 变量声明
        uint24 fee, // 语句
        uint256 amountIn, // 语句
        uint160 sqrtPriceLimitX96 // 语句
    ) public override returns (uint256 amountOut) { // 开始块
        bool zeroForOne = tokenIn < tokenOut; // 变量声明

        try // 语句
            getPool(tokenIn, tokenOut, fee).swap( // 语句
                address(this), // address(0) might cause issues with some tokens
                zeroForOne, // 语句
                amountIn.toInt256(), // 语句
                sqrtPriceLimitX96 == 0 // 赋值或声明
                    ? (zeroForOne ? TickMath.MIN_SQRT_RATIO + 1 : TickMath.MAX_SQRT_RATIO - 1) // 语句
                    : sqrtPriceLimitX96, // 语句
                abi.encodePacked(tokenIn, fee, tokenOut) // 语句
            ) // 语句
        {} catch (bytes memory reason) { // 开始块
            return parseRevertReason(reason); // 返回语句
        } // 结束块
    } // 结束块

    /// @inheritdoc IQuoter
    function quoteExactInput(bytes memory path, uint256 amountIn) external override returns (uint256 amountOut) { // 开始块
        while (true) { // 开始块
            bool hasMultiplePools = path.hasMultiplePools(); // 变量声明

            (address tokenIn, address tokenOut, uint24 fee) = path.decodeFirstPool(); // 赋值或声明

            // the outputs of prior swaps become the inputs to subsequent ones
            amountIn = quoteExactInputSingle(tokenIn, tokenOut, fee, amountIn, 0); // 赋值或声明

            // decide whether to continue or terminate
            if (hasMultiplePools) { // 开始块
                path = path.skipToken(); // 赋值或声明
            } else { // 结束块
                return amountIn; // 返回语句
            } // 结束块
        } // 结束块
    } // 结束块

    /// @inheritdoc IQuoter
    function quoteExactOutputSingle( // 函数声明
        address tokenIn, // 变量声明
        address tokenOut, // 变量声明
        uint24 fee, // 语句
        uint256 amountOut, // 语句
        uint160 sqrtPriceLimitX96 // 语句
    ) public override returns (uint256 amountIn) { // 开始块
        bool zeroForOne = tokenIn < tokenOut; // 变量声明

        // if no price limit has been specified, cache the output amount for comparison in the swap callback
        if (sqrtPriceLimitX96 == 0) amountOutCached = amountOut; // if 分支
        try // 语句
            getPool(tokenIn, tokenOut, fee).swap( // 语句
                address(this), // address(0) might cause issues with some tokens
                zeroForOne, // 语句
                -amountOut.toInt256(), // 语句
                sqrtPriceLimitX96 == 0 // 赋值或声明
                    ? (zeroForOne ? TickMath.MIN_SQRT_RATIO + 1 : TickMath.MAX_SQRT_RATIO - 1) // 语句
                    : sqrtPriceLimitX96, // 语句
                abi.encodePacked(tokenOut, fee, tokenIn) // 语句
            ) // 语句
        {} catch (bytes memory reason) { // 开始块
            if (sqrtPriceLimitX96 == 0) delete amountOutCached; // clear cache
            return parseRevertReason(reason); // 返回语句
        } // 结束块
    } // 结束块

    /// @inheritdoc IQuoter
    function quoteExactOutput(bytes memory path, uint256 amountOut) external override returns (uint256 amountIn) { // 开始块
        while (true) { // 开始块
            bool hasMultiplePools = path.hasMultiplePools(); // 变量声明

            (address tokenOut, address tokenIn, uint24 fee) = path.decodeFirstPool(); // 赋值或声明

            // the inputs of prior swaps become the outputs of subsequent ones
            amountOut = quoteExactOutputSingle(tokenIn, tokenOut, fee, amountOut, 0); // 赋值或声明

            // decide whether to continue or terminate
            if (hasMultiplePools) { // 开始块
                path = path.skipToken(); // 赋值或声明
            } else { // 结束块
                return amountOut; // 返回语句
            } // 结束块
        } // 结束块
    } // 结束块
} // 结束块

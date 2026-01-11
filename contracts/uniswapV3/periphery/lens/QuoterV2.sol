// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity =0.7.6; // 编译器版本声明
pragma abicoder v2; // 编译器版本声明

import '../../core/libraries/SafeCast.sol'; // 导入依赖
import '../../core/libraries/TickMath.sol'; // 导入依赖
import '../../core/libraries/TickBitmap.sol'; // 导入依赖
import '../../core/interfaces/IUniswapV3Pool.sol'; // 导入依赖
import '../../core/interfaces/callback/IUniswapV3SwapCallback.sol'; // 导入依赖

import '../interfaces/IQuoterV2.sol'; // 导入依赖
import '../base/PeripheryImmutableState.sol'; // 导入依赖
import '../libraries/Path.sol'; // 导入依赖
import '../libraries/PoolAddress.sol'; // 导入依赖
import '../libraries/CallbackValidation.sol'; // 导入依赖
import '../libraries/PoolTicksCounter.sol'; // 导入依赖

/// @title Provides quotes for swaps
/// @notice Allows getting the expected amount out or amount in for a given swap without executing the swap
/// @dev These functions are not gas efficient and should _not_ be called on chain. Instead, optimistically execute
/// the swap and check the amounts in the callback.
contract QuoterV2 is IQuoterV2, IUniswapV3SwapCallback, PeripheryImmutableState { // 开始块
    using Path for bytes; // using 指令
    using SafeCast for uint256; // using 指令
    using PoolTicksCounter for IUniswapV3Pool; // using 指令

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

        IUniswapV3Pool pool = getPool(tokenIn, tokenOut, fee); // 赋值或声明
        (uint160 sqrtPriceX96After, int24 tickAfter, , , , , ) = pool.slot0(); // 赋值或声明

        if (isExactInput) { // 开始块
            assembly { // 开始块
                let ptr := mload(0x40) // 赋值或声明
                mstore(ptr, amountReceived) // 语句
                mstore(add(ptr, 0x20), sqrtPriceX96After) // 语句
                mstore(add(ptr, 0x40), tickAfter) // 语句
                revert(ptr, 96) // revert 语句
            } // 结束块
        } else { // 结束块
            // if the cache has been populated, ensure that the full output amount has been received
            if (amountOutCached != 0) require(amountReceived == amountOutCached); // if 分支
            assembly { // 开始块
                let ptr := mload(0x40) // 赋值或声明
                mstore(ptr, amountToPay) // 语句
                mstore(add(ptr, 0x20), sqrtPriceX96After) // 语句
                mstore(add(ptr, 0x40), tickAfter) // 语句
                revert(ptr, 96) // revert 语句
            } // 结束块
        } // 结束块
    } // 结束块

    /// @dev Parses a revert reason that should contain the numeric quote
    function parseRevertReason(bytes memory reason) // 函数声明
        private // 语句
        pure // 语句
        returns ( // 语句
            uint256 amount, // 语句
            uint160 sqrtPriceX96After, // 语句
            int24 tickAfter // 语句
        ) // 语句
    { // 开始块
        if (reason.length != 96) { // 开始块
            if (reason.length < 68) revert('Unexpected error'); // if 分支
            assembly { // 开始块
                reason := add(reason, 0x04) // 赋值或声明
            } // 结束块
            revert(abi.decode(reason, (string))); // revert 语句
        } // 结束块
        return abi.decode(reason, (uint256, uint160, int24)); // 返回语句
    } // 结束块

    function handleRevert( // 函数声明
        bytes memory reason, // 变量声明
        IUniswapV3Pool pool, // 语句
        uint256 gasEstimate // 语句
    ) // 语句
        private // 语句
        view // 语句
        returns ( // 语句
            uint256 amount, // 语句
            uint160 sqrtPriceX96After, // 语句
            uint32 initializedTicksCrossed, // 语句
            uint256 // 语句
        ) // 语句
    { // 开始块
        int24 tickBefore; // 语句
        int24 tickAfter; // 语句
        (, tickBefore, , , , , ) = pool.slot0(); // 赋值或声明
        (amount, sqrtPriceX96After, tickAfter) = parseRevertReason(reason); // 赋值或声明

        initializedTicksCrossed = pool.countInitializedTicksCrossed(tickBefore, tickAfter); // 赋值或声明

        return (amount, sqrtPriceX96After, initializedTicksCrossed, gasEstimate); // 返回语句
    } // 结束块

    function quoteExactInputSingle(QuoteExactInputSingleParams memory params) // 函数声明
        public // 语句
        override // 语句
        returns ( // 语句
            uint256 amountOut, // 语句
            uint160 sqrtPriceX96After, // 语句
            uint32 initializedTicksCrossed, // 语句
            uint256 gasEstimate // 语句
        ) // 语句
    { // 开始块
        bool zeroForOne = params.tokenIn < params.tokenOut; // 变量声明
        IUniswapV3Pool pool = getPool(params.tokenIn, params.tokenOut, params.fee); // 赋值或声明

        uint256 gasBefore = gasleft(); // 赋值或声明
        try // 语句
            pool.swap( // 语句
                address(this), // address(0) might cause issues with some tokens
                zeroForOne, // 语句
                params.amountIn.toInt256(), // 语句
                params.sqrtPriceLimitX96 == 0 // 赋值或声明
                    ? (zeroForOne ? TickMath.MIN_SQRT_RATIO + 1 : TickMath.MAX_SQRT_RATIO - 1) // 语句
                    : params.sqrtPriceLimitX96, // 语句
                abi.encodePacked(params.tokenIn, params.fee, params.tokenOut) // 语句
            ) // 语句
        {} catch (bytes memory reason) { // 开始块
            gasEstimate = gasBefore - gasleft(); // 赋值或声明
            return handleRevert(reason, pool, gasEstimate); // 返回语句
        } // 结束块
    } // 结束块

    function quoteExactInput(bytes memory path, uint256 amountIn) // 函数声明
        public // 语句
        override // 语句
        returns ( // 语句
            uint256 amountOut, // 语句
            uint160[] memory sqrtPriceX96AfterList, // 语句
            uint32[] memory initializedTicksCrossedList, // 语句
            uint256 gasEstimate // 语句
        ) // 语句
    { // 开始块
        sqrtPriceX96AfterList = new uint160[](path.numPools()); // 赋值或声明
        initializedTicksCrossedList = new uint32[](path.numPools()); // 赋值或声明

        uint256 i = 0; // 赋值或声明
        while (true) { // 开始块
            (address tokenIn, address tokenOut, uint24 fee) = path.decodeFirstPool(); // 赋值或声明

            // the outputs of prior swaps become the inputs to subsequent ones
            (uint256 _amountOut, uint160 _sqrtPriceX96After, uint32 _initializedTicksCrossed, uint256 _gasEstimate) = // 赋值或声明
                quoteExactInputSingle( // 语句
                    QuoteExactInputSingleParams({ // 开始块
                        tokenIn: tokenIn, // 语句
                        tokenOut: tokenOut, // 语句
                        fee: fee, // 语句
                        amountIn: amountIn, // 语句
                        sqrtPriceLimitX96: 0 // 语句
                    }) // 结束块
                ); // 语句

            sqrtPriceX96AfterList[i] = _sqrtPriceX96After; // 赋值或声明
            initializedTicksCrossedList[i] = _initializedTicksCrossed; // 赋值或声明
            amountIn = _amountOut; // 赋值或声明
            gasEstimate += _gasEstimate; // 赋值或声明
            i++; // 语句

            // decide whether to continue or terminate
            if (path.hasMultiplePools()) { // 开始块
                path = path.skipToken(); // 赋值或声明
            } else { // 结束块
                return (amountIn, sqrtPriceX96AfterList, initializedTicksCrossedList, gasEstimate); // 返回语句
            } // 结束块
        } // 结束块
    } // 结束块

    function quoteExactOutputSingle(QuoteExactOutputSingleParams memory params) // 函数声明
        public // 语句
        override // 语句
        returns ( // 语句
            uint256 amountIn, // 语句
            uint160 sqrtPriceX96After, // 语句
            uint32 initializedTicksCrossed, // 语句
            uint256 gasEstimate // 语句
        ) // 语句
    { // 开始块
        bool zeroForOne = params.tokenIn < params.tokenOut; // 变量声明
        IUniswapV3Pool pool = getPool(params.tokenIn, params.tokenOut, params.fee); // 赋值或声明

        // if no price limit has been specified, cache the output amount for comparison in the swap callback
        if (params.sqrtPriceLimitX96 == 0) amountOutCached = params.amount; // if 分支
        uint256 gasBefore = gasleft(); // 赋值或声明
        try // 语句
            pool.swap( // 语句
                address(this), // address(0) might cause issues with some tokens
                zeroForOne, // 语句
                -params.amount.toInt256(), // 语句
                params.sqrtPriceLimitX96 == 0 // 赋值或声明
                    ? (zeroForOne ? TickMath.MIN_SQRT_RATIO + 1 : TickMath.MAX_SQRT_RATIO - 1) // 语句
                    : params.sqrtPriceLimitX96, // 语句
                abi.encodePacked(params.tokenOut, params.fee, params.tokenIn) // 语句
            ) // 语句
        {} catch (bytes memory reason) { // 开始块
            gasEstimate = gasBefore - gasleft(); // 赋值或声明
            if (params.sqrtPriceLimitX96 == 0) delete amountOutCached; // clear cache
            return handleRevert(reason, pool, gasEstimate); // 返回语句
        } // 结束块
    } // 结束块

    function quoteExactOutput(bytes memory path, uint256 amountOut) // 函数声明
        public // 语句
        override // 语句
        returns ( // 语句
            uint256 amountIn, // 语句
            uint160[] memory sqrtPriceX96AfterList, // 语句
            uint32[] memory initializedTicksCrossedList, // 语句
            uint256 gasEstimate // 语句
        ) // 语句
    { // 开始块
        sqrtPriceX96AfterList = new uint160[](path.numPools()); // 赋值或声明
        initializedTicksCrossedList = new uint32[](path.numPools()); // 赋值或声明

        uint256 i = 0; // 赋值或声明
        while (true) { // 开始块
            (address tokenOut, address tokenIn, uint24 fee) = path.decodeFirstPool(); // 赋值或声明

            // the inputs of prior swaps become the outputs of subsequent ones
            (uint256 _amountIn, uint160 _sqrtPriceX96After, uint32 _initializedTicksCrossed, uint256 _gasEstimate) = // 赋值或声明
                quoteExactOutputSingle( // 语句
                    QuoteExactOutputSingleParams({ // 开始块
                        tokenIn: tokenIn, // 语句
                        tokenOut: tokenOut, // 语句
                        amount: amountOut, // 语句
                        fee: fee, // 语句
                        sqrtPriceLimitX96: 0 // 语句
                    }) // 结束块
                ); // 语句

            sqrtPriceX96AfterList[i] = _sqrtPriceX96After; // 赋值或声明
            initializedTicksCrossedList[i] = _initializedTicksCrossed; // 赋值或声明
            amountOut = _amountIn; // 赋值或声明
            gasEstimate += _gasEstimate; // 赋值或声明
            i++; // 语句

            // decide whether to continue or terminate
            if (path.hasMultiplePools()) { // 开始块
                path = path.skipToken(); // 赋值或声明
            } else { // 结束块
                return (amountOut, sqrtPriceX96AfterList, initializedTicksCrossedList, gasEstimate); // 返回语句
            } // 结束块
        } // 结束块
    } // 结束块
} // 结束块

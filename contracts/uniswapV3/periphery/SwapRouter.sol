// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity =0.7.6; // 编译器版本声明
pragma abicoder v2; // 编译器版本声明

import '../core/libraries/SafeCast.sol'; // 导入依赖
import '../core/libraries/TickMath.sol'; // 导入依赖
import '../core/interfaces/IUniswapV3Pool.sol'; // 导入依赖

import './interfaces/ISwapRouter.sol'; // 导入依赖
import './base/PeripheryImmutableState.sol'; // 导入依赖
import './base/PeripheryValidation.sol'; // 导入依赖
import './base/PeripheryPaymentsWithFee.sol'; // 导入依赖
import './base/Multicall.sol'; // 导入依赖
import './base/SelfPermit.sol'; // 导入依赖
import './libraries/Path.sol'; // 导入依赖
import './libraries/PoolAddress.sol'; // 导入依赖
import './libraries/CallbackValidation.sol'; // 导入依赖
import './interfaces/external/IWETH9.sol'; // 导入依赖

/// @title Uniswap V3 Swap Router
/// @notice Router for stateless execution of swaps against Uniswap V3
contract SwapRouter is // 类型声明
    ISwapRouter, // 语句
    PeripheryImmutableState, // 语句
    PeripheryValidation, // 语句
    PeripheryPaymentsWithFee, // 语句
    Multicall, // 语句
    SelfPermit // 语句
{ // 开始块
    using Path for bytes; // using 指令
    using SafeCast for uint256; // using 指令

    /// @dev Used as the placeholder value for amountInCached, because the computed amount in for an exact output swap
    /// can never actually be this value
    uint256 private constant DEFAULT_AMOUNT_IN_CACHED = type(uint256).max; // 赋值或声明

    /// @dev Transient storage variable used for returning the computed amount in for an exact output swap.
    uint256 private amountInCached = DEFAULT_AMOUNT_IN_CACHED; // 赋值或声明

    constructor(address _factory, address _WETH9) PeripheryImmutableState(_factory, _WETH9) {} // 构造函数声明

    /// @dev Returns the pool for the given token pair and fee. The pool contract may or may not exist.
    function getPool( // 函数声明
        address tokenA, // 变量声明
        address tokenB, // 变量声明
        uint24 fee // 语句
    ) private view returns (IUniswapV3Pool) { // 开始块
        return IUniswapV3Pool(PoolAddress.computeAddress(factory, PoolAddress.getPoolKey(tokenA, tokenB, fee))); // 返回语句
    } // 结束块

    struct SwapCallbackData { // 开始块
        bytes path; // 变量声明
        address payer; // 变量声明
    } // 结束块

    /// @inheritdoc IUniswapV3SwapCallback
    function uniswapV3SwapCallback( // 函数声明
        int256 amount0Delta, // 语句
        int256 amount1Delta, // 语句
        bytes calldata _data // 变量声明
    ) external override { // 开始块
        require(amount0Delta > 0 || amount1Delta > 0); // swaps entirely within 0-liquidity regions are not supported
        SwapCallbackData memory data = abi.decode(_data, (SwapCallbackData)); // 赋值或声明
        (address tokenIn, address tokenOut, uint24 fee) = data.path.decodeFirstPool(); // 赋值或声明
        CallbackValidation.verifyCallback(factory, tokenIn, tokenOut, fee); // 语句

        (bool isExactInput, uint256 amountToPay) = // 赋值或声明
            amount0Delta > 0 // 语句
                ? (tokenIn < tokenOut, uint256(amount0Delta)) // 语句
                : (tokenOut < tokenIn, uint256(amount1Delta)); // 语句
        if (isExactInput) { // 开始块
            pay(tokenIn, data.payer, msg.sender, amountToPay); // 语句
        } else { // 结束块
            // either initiate the next swap or pay
            if (data.path.hasMultiplePools()) { // 开始块
                data.path = data.path.skipToken(); // 赋值或声明
                exactOutputInternal(amountToPay, msg.sender, 0, data); // 语句
            } else { // 结束块
                amountInCached = amountToPay; // 赋值或声明
                tokenIn = tokenOut; // swap in/out because exact output swaps are reversed
                pay(tokenIn, data.payer, msg.sender, amountToPay); // 语句
            } // 结束块
        } // 结束块
    } // 结束块

    /// @dev Performs a single exact input swap
    function exactInputInternal( // 函数声明
        uint256 amountIn, // 语句
        address recipient, // 变量声明
        uint160 sqrtPriceLimitX96, // 语句
        SwapCallbackData memory data // 语句
    ) private returns (uint256 amountOut) { // 开始块
        // allow swapping to the router address with address 0
        if (recipient == address(0)) recipient = address(this); // if 分支

        (address tokenIn, address tokenOut, uint24 fee) = data.path.decodeFirstPool(); // 赋值或声明

        bool zeroForOne = tokenIn < tokenOut; // 变量声明

        (int256 amount0, int256 amount1) = // 赋值或声明
            getPool(tokenIn, tokenOut, fee).swap( // 语句
                recipient, // 语句
                zeroForOne, // 语句
                amountIn.toInt256(), // 语句
                sqrtPriceLimitX96 == 0 // 赋值或声明
                    ? (zeroForOne ? TickMath.MIN_SQRT_RATIO + 1 : TickMath.MAX_SQRT_RATIO - 1) // 语句
                    : sqrtPriceLimitX96, // 语句
                abi.encode(data) // 语句
            ); // 语句

        return uint256(-(zeroForOne ? amount1 : amount0)); // 返回语句
    } // 结束块

    /// @inheritdoc ISwapRouter
    function exactInputSingle(ExactInputSingleParams calldata params) // 函数声明
        external // 语句
        payable // 语句
        override // 语句
        checkDeadline(params.deadline) // 语句
        returns (uint256 amountOut) // 语句
    { // 开始块
        amountOut = exactInputInternal( // 赋值或声明
            params.amountIn, // 语句
            params.recipient, // 语句
            params.sqrtPriceLimitX96, // 语句
            SwapCallbackData({path: abi.encodePacked(params.tokenIn, params.fee, params.tokenOut), payer: msg.sender}) // 语句
        ); // 语句
        require(amountOut >= params.amountOutMinimum, 'Too little received'); // require 条件
    } // 结束块

    /// @inheritdoc ISwapRouter
    function exactInput(ExactInputParams memory params) // 函数声明
        external // 语句
        payable // 语句
        override // 语句
        checkDeadline(params.deadline) // 语句
        returns (uint256 amountOut) // 语句
    { // 开始块
        address payer = msg.sender; // msg.sender pays for the first hop

        while (true) { // 开始块
            bool hasMultiplePools = params.path.hasMultiplePools(); // 变量声明

            // the outputs of prior swaps become the inputs to subsequent ones
            params.amountIn = exactInputInternal( // 赋值或声明
                params.amountIn, // 语句
                hasMultiplePools ? address(this) : params.recipient, // for intermediate swaps, this contract custodies
                0, // 语句
                SwapCallbackData({ // 开始块
                    path: params.path.getFirstPool(), // only the first pool in the path is necessary
                    payer: payer // 语句
                }) // 结束块
            ); // 语句

            // decide whether to continue or terminate
            if (hasMultiplePools) { // 开始块
                payer = address(this); // at this point, the caller has paid
                params.path = params.path.skipToken(); // 赋值或声明
            } else { // 结束块
                amountOut = params.amountIn; // 赋值或声明
                break; // 语句
            } // 结束块
        } // 结束块

        require(amountOut >= params.amountOutMinimum, 'Too little received'); // require 条件
    } // 结束块

    /// @dev Performs a single exact output swap
    function exactOutputInternal( // 函数声明
        uint256 amountOut, // 语句
        address recipient, // 变量声明
        uint160 sqrtPriceLimitX96, // 语句
        SwapCallbackData memory data // 语句
    ) private returns (uint256 amountIn) { // 开始块
        // allow swapping to the router address with address 0
        if (recipient == address(0)) recipient = address(this); // if 分支

        (address tokenOut, address tokenIn, uint24 fee) = data.path.decodeFirstPool(); // 赋值或声明

        bool zeroForOne = tokenIn < tokenOut; // 变量声明

        (int256 amount0Delta, int256 amount1Delta) = // 赋值或声明
            getPool(tokenIn, tokenOut, fee).swap( // 语句
                recipient, // 语句
                zeroForOne, // 语句
                -amountOut.toInt256(), // 语句
                sqrtPriceLimitX96 == 0 // 赋值或声明
                    ? (zeroForOne ? TickMath.MIN_SQRT_RATIO + 1 : TickMath.MAX_SQRT_RATIO - 1) // 语句
                    : sqrtPriceLimitX96, // 语句
                abi.encode(data) // 语句
            ); // 语句

        uint256 amountOutReceived; // 语句
        (amountIn, amountOutReceived) = zeroForOne // 赋值或声明
            ? (uint256(amount0Delta), uint256(-amount1Delta)) // 语句
            : (uint256(amount1Delta), uint256(-amount0Delta)); // 语句
        // it's technically possible to not receive the full output amount,
        // so if no price limit has been specified, require this possibility away
        if (sqrtPriceLimitX96 == 0) require(amountOutReceived == amountOut); // if 分支
    } // 结束块

    /// @inheritdoc ISwapRouter
    function exactOutputSingle(ExactOutputSingleParams calldata params) // 函数声明
        external // 语句
        payable // 语句
        override // 语句
        checkDeadline(params.deadline) // 语句
        returns (uint256 amountIn) // 语句
    { // 开始块
        // avoid an SLOAD by using the swap return data
        amountIn = exactOutputInternal( // 赋值或声明
            params.amountOut, // 语句
            params.recipient, // 语句
            params.sqrtPriceLimitX96, // 语句
            SwapCallbackData({path: abi.encodePacked(params.tokenOut, params.fee, params.tokenIn), payer: msg.sender}) // 语句
        ); // 语句

        require(amountIn <= params.amountInMaximum, 'Too much requested'); // require 条件
        // has to be reset even though we don't use it in the single hop case
        amountInCached = DEFAULT_AMOUNT_IN_CACHED; // 赋值或声明
    } // 结束块

    /// @inheritdoc ISwapRouter
    function exactOutput(ExactOutputParams calldata params) // 函数声明
        external // 语句
        payable // 语句
        override // 语句
        checkDeadline(params.deadline) // 语句
        returns (uint256 amountIn) // 语句
    { // 开始块
        // it's okay that the payer is fixed to msg.sender here, as they're only paying for the "final" exact output
        // swap, which happens first, and subsequent swaps are paid for within nested callback frames
        exactOutputInternal( // 语句
            params.amountOut, // 语句
            params.recipient, // 语句
            0, // 语句
            SwapCallbackData({path: params.path, payer: msg.sender}) // 语句
        ); // 语句

        amountIn = amountInCached; // 赋值或声明
        require(amountIn <= params.amountInMaximum, 'Too much requested'); // require 条件
        amountInCached = DEFAULT_AMOUNT_IN_CACHED; // 赋值或声明
    } // 结束块
} // 结束块

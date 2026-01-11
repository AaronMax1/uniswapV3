// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.6.8 <0.8.0; // 编译器版本声明

import '../../core/interfaces/IUniswapV3Pool.sol'; // 导入依赖
import '../../core/libraries/FixedPoint128.sol'; // 导入依赖
import '../../core/libraries/TickMath.sol'; // 导入依赖
import '../../core/libraries/Tick.sol'; // 导入依赖
import '../interfaces/INonfungiblePositionManager.sol'; // 导入依赖
import './LiquidityAmounts.sol'; // 导入依赖
import './PoolAddress.sol'; // 导入依赖
import './PositionKey.sol'; // 导入依赖

/// @title Returns information about the token value held in a Uniswap V3 NFT
library PositionValue { // 开始块
    /// @notice Returns the total amounts of token0 and token1, i.e. the sum of fees and principal
    /// that a given nonfungible position manager token is worth
    /// @param positionManager The Uniswap V3 NonfungiblePositionManager
    /// @param tokenId The tokenId of the token for which to get the total value
    /// @param sqrtRatioX96 The square root price X96 for which to calculate the principal amounts
    /// @return amount0 The total amount of token0 including principal and fees
    /// @return amount1 The total amount of token1 including principal and fees
    function total( // 函数声明
        INonfungiblePositionManager positionManager, // 语句
        uint256 tokenId, // 语句
        uint160 sqrtRatioX96 // 语句
    ) internal view returns (uint256 amount0, uint256 amount1) { // 开始块
        (uint256 amount0Principal, uint256 amount1Principal) = principal(positionManager, tokenId, sqrtRatioX96); // 赋值或声明
        (uint256 amount0Fee, uint256 amount1Fee) = fees(positionManager, tokenId); // 赋值或声明
        return (amount0Principal + amount0Fee, amount1Principal + amount1Fee); // 返回语句
    } // 结束块

    /// @notice Calculates the principal (currently acting as liquidity) owed to the token owner in the event
    /// that the position is burned
    /// @param positionManager The Uniswap V3 NonfungiblePositionManager
    /// @param tokenId The tokenId of the token for which to get the total principal owed
    /// @param sqrtRatioX96 The square root price X96 for which to calculate the principal amounts
    /// @return amount0 The principal amount of token0
    /// @return amount1 The principal amount of token1
    function principal( // 函数声明
        INonfungiblePositionManager positionManager, // 语句
        uint256 tokenId, // 语句
        uint160 sqrtRatioX96 // 语句
    ) internal view returns (uint256 amount0, uint256 amount1) { // 开始块
        (, , , , , int24 tickLower, int24 tickUpper, uint128 liquidity, , , , ) = positionManager.positions(tokenId); // 赋值或声明

        return // 返回语句
            LiquidityAmounts.getAmountsForLiquidity( // 语句
                sqrtRatioX96, // 语句
                TickMath.getSqrtRatioAtTick(tickLower), // 语句
                TickMath.getSqrtRatioAtTick(tickUpper), // 语句
                liquidity // 语句
            ); // 语句
    } // 结束块

    struct FeeParams { // 开始块
        address token0; // 变量声明
        address token1; // 变量声明
        uint24 fee; // 语句
        int24 tickLower; // 语句
        int24 tickUpper; // 语句
        uint128 liquidity; // 语句
        uint256 positionFeeGrowthInside0LastX128; // 语句
        uint256 positionFeeGrowthInside1LastX128; // 语句
        uint256 tokensOwed0; // 语句
        uint256 tokensOwed1; // 语句
    } // 结束块

    /// @notice Calculates the total fees owed to the token owner
    /// @param positionManager The Uniswap V3 NonfungiblePositionManager
    /// @param tokenId The tokenId of the token for which to get the total fees owed
    /// @return amount0 The amount of fees owed in token0
    /// @return amount1 The amount of fees owed in token1
    function fees(INonfungiblePositionManager positionManager, uint256 tokenId) // 函数声明
        internal // 语句
        view // 语句
        returns (uint256 amount0, uint256 amount1) // 语句
    { // 开始块
        ( // 语句
            , // 语句
            , // 语句
            address token0, // 变量声明
            address token1, // 变量声明
            uint24 fee, // 语句
            int24 tickLower, // 语句
            int24 tickUpper, // 语句
            uint128 liquidity, // 语句
            uint256 positionFeeGrowthInside0LastX128, // 语句
            uint256 positionFeeGrowthInside1LastX128, // 语句
            uint256 tokensOwed0, // 语句
            uint256 tokensOwed1 // 语句
        ) = positionManager.positions(tokenId); // 赋值或声明

        return // 返回语句
            _fees( // 语句
                positionManager, // 语句
                FeeParams({ // 开始块
                    token0: token0, // 语句
                    token1: token1, // 语句
                    fee: fee, // 语句
                    tickLower: tickLower, // 语句
                    tickUpper: tickUpper, // 语句
                    liquidity: liquidity, // 语句
                    positionFeeGrowthInside0LastX128: positionFeeGrowthInside0LastX128, // 语句
                    positionFeeGrowthInside1LastX128: positionFeeGrowthInside1LastX128, // 语句
                    tokensOwed0: tokensOwed0, // 语句
                    tokensOwed1: tokensOwed1 // 语句
                }) // 结束块
            ); // 语句
    } // 结束块

    function _fees(INonfungiblePositionManager positionManager, FeeParams memory feeParams) // 函数声明
        private // 语句
        view // 语句
        returns (uint256 amount0, uint256 amount1) // 语句
    { // 开始块
        (uint256 poolFeeGrowthInside0LastX128, uint256 poolFeeGrowthInside1LastX128) = // 赋值或声明
            _getFeeGrowthInside( // 语句
                IUniswapV3Pool( // 语句
                    PoolAddress.computeAddress( // 语句
                        positionManager.factory(), // 语句
                        PoolAddress.PoolKey({token0: feeParams.token0, token1: feeParams.token1, fee: feeParams.fee}) // 语句
                    ) // 语句
                ), // 语句
                feeParams.tickLower, // 语句
                feeParams.tickUpper // 语句
            ); // 语句

        amount0 = // 赋值或声明
            FullMath.mulDiv( // 语句
                poolFeeGrowthInside0LastX128 - feeParams.positionFeeGrowthInside0LastX128, // 语句
                feeParams.liquidity, // 语句
                FixedPoint128.Q128 // 语句
            ) + // 语句
            feeParams.tokensOwed0; // 语句

        amount1 = // 赋值或声明
            FullMath.mulDiv( // 语句
                poolFeeGrowthInside1LastX128 - feeParams.positionFeeGrowthInside1LastX128, // 语句
                feeParams.liquidity, // 语句
                FixedPoint128.Q128 // 语句
            ) + // 语句
            feeParams.tokensOwed1; // 语句
    } // 结束块

    function _getFeeGrowthInside( // 函数声明
        IUniswapV3Pool pool, // 语句
        int24 tickLower, // 语句
        int24 tickUpper // 语句
    ) private view returns (uint256 feeGrowthInside0X128, uint256 feeGrowthInside1X128) { // 开始块
        (, int24 tickCurrent, , , , , ) = pool.slot0(); // 赋值或声明
        (, , uint256 lowerFeeGrowthOutside0X128, uint256 lowerFeeGrowthOutside1X128, , , , ) = pool.ticks(tickLower); // 赋值或声明
        (, , uint256 upperFeeGrowthOutside0X128, uint256 upperFeeGrowthOutside1X128, , , , ) = pool.ticks(tickUpper); // 赋值或声明

        if (tickCurrent < tickLower) { // 开始块
            feeGrowthInside0X128 = lowerFeeGrowthOutside0X128 - upperFeeGrowthOutside0X128; // 赋值或声明
            feeGrowthInside1X128 = lowerFeeGrowthOutside1X128 - upperFeeGrowthOutside1X128; // 赋值或声明
        } else if (tickCurrent < tickUpper) { // 结束块
            uint256 feeGrowthGlobal0X128 = pool.feeGrowthGlobal0X128(); // 赋值或声明
            uint256 feeGrowthGlobal1X128 = pool.feeGrowthGlobal1X128(); // 赋值或声明
            feeGrowthInside0X128 = feeGrowthGlobal0X128 - lowerFeeGrowthOutside0X128 - upperFeeGrowthOutside0X128; // 赋值或声明
            feeGrowthInside1X128 = feeGrowthGlobal1X128 - lowerFeeGrowthOutside1X128 - upperFeeGrowthOutside1X128; // 赋值或声明
        } else { // 结束块
            feeGrowthInside0X128 = upperFeeGrowthOutside0X128 - lowerFeeGrowthOutside0X128; // 赋值或声明
            feeGrowthInside1X128 = upperFeeGrowthOutside1X128 - lowerFeeGrowthOutside1X128; // 赋值或声明
        } // 结束块
    } // 结束块
} // 结束块

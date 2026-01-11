// SPDX-License-Identifier: BUSL-1.1
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

import './FullMath.sol'; // 导入依赖
import './FixedPoint128.sol'; // 导入依赖
import './LiquidityMath.sol'; // 导入依赖

/// @title Position
/// @notice Positions represent an owner address' liquidity between a lower and upper tick boundary
/// @dev Positions store additional state for tracking fees owed to the position
library Position { // 开始块
    // info stored for each user's position
    struct Info { // 开始块
        // the amount of liquidity owned by this position
        uint128 liquidity; // 语句
        // fee growth per unit of liquidity as of the last update to liquidity or fees owed
        uint256 feeGrowthInside0LastX128; // 语句
        uint256 feeGrowthInside1LastX128; // 语句
        // the fees owed to the position owner in token0/token1
        uint128 tokensOwed0; // 语句
        uint128 tokensOwed1; // 语句
    } // 结束块

    /// @notice Returns the Info struct of a position, given an owner and position boundaries
    /// @param self The mapping containing all user positions
    /// @param owner The address of the position owner
    /// @param tickLower The lower tick boundary of the position
    /// @param tickUpper The upper tick boundary of the position
    /// @return position The position info struct of the given owners' position
    function get( // 函数声明
        mapping(bytes32 => Info) storage self, // 变量声明
        address owner, // 变量声明
        int24 tickLower, // 语句
        int24 tickUpper // 语句
    ) internal view returns (Position.Info storage position) { // 开始块
        position = self[keccak256(abi.encodePacked(owner, tickLower, tickUpper))]; // 赋值或声明
    } // 结束块

    /// @notice Credits accumulated fees to a user's position
    /// @param self The individual position to update
    /// @param liquidityDelta The change in pool liquidity as a result of the position update
    /// @param feeGrowthInside0X128 The all-time fee growth in token0, per unit of liquidity, inside the position's tick boundaries
    /// @param feeGrowthInside1X128 The all-time fee growth in token1, per unit of liquidity, inside the position's tick boundaries
    function update( // 函数声明
        Info storage self, // 语句
        int128 liquidityDelta, // 语句
        uint256 feeGrowthInside0X128, // 语句
        uint256 feeGrowthInside1X128 // 语句
    ) internal { // 开始块
        Info memory _self = self; // 赋值或声明

        uint128 liquidityNext; // 语句
        if (liquidityDelta == 0) { // 开始块
            require(_self.liquidity > 0, 'NP'); // disallow pokes for 0 liquidity positions
            liquidityNext = _self.liquidity; // 赋值或声明
        } else { // 结束块
            liquidityNext = LiquidityMath.addDelta(_self.liquidity, liquidityDelta); // 赋值或声明
        } // 结束块

        // calculate accumulated fees
        uint128 tokensOwed0 = // 赋值或声明
            uint128( // 语句
                FullMath.mulDiv( // 语句
                    feeGrowthInside0X128 - _self.feeGrowthInside0LastX128, // 语句
                    _self.liquidity, // 语句
                    FixedPoint128.Q128 // 语句
                ) // 语句
            ); // 语句
        uint128 tokensOwed1 = // 赋值或声明
            uint128( // 语句
                FullMath.mulDiv( // 语句
                    feeGrowthInside1X128 - _self.feeGrowthInside1LastX128, // 语句
                    _self.liquidity, // 语句
                    FixedPoint128.Q128 // 语句
                ) // 语句
            ); // 语句

        // update the position
        if (liquidityDelta != 0) self.liquidity = liquidityNext; // if 分支
        self.feeGrowthInside0LastX128 = feeGrowthInside0X128; // 赋值或声明
        self.feeGrowthInside1LastX128 = feeGrowthInside1X128; // 赋值或声明
        if (tokensOwed0 > 0 || tokensOwed1 > 0) { // 开始块
            // overflow is acceptable, have to withdraw before you hit type(uint128).max fees
            self.tokensOwed0 += tokensOwed0; // 赋值或声明
            self.tokensOwed1 += tokensOwed1; // 赋值或声明
        } // 结束块
    } // 结束块
} // 结束块

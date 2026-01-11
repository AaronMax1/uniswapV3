// SPDX-License-Identifier: BUSL-1.1
pragma solidity =0.7.6; // 编译器版本声明

import './interfaces/IUniswapV3Pool.sol'; // 导入依赖

import './NoDelegateCall.sol'; // 导入依赖

import './libraries/LowGasSafeMath.sol'; // 导入依赖
import './libraries/SafeCast.sol'; // 导入依赖
import './libraries/Tick.sol'; // 导入依赖
import './libraries/TickBitmap.sol'; // 导入依赖
import './libraries/Position.sol'; // 导入依赖
import './libraries/Oracle.sol'; // 导入依赖

import './libraries/FullMath.sol'; // 导入依赖
import './libraries/FixedPoint128.sol'; // 导入依赖
import './libraries/TransferHelper.sol'; // 导入依赖
import './libraries/TickMath.sol'; // 导入依赖
import './libraries/LiquidityMath.sol'; // 导入依赖
import './libraries/SqrtPriceMath.sol'; // 导入依赖
import './libraries/SwapMath.sol'; // 导入依赖

import './interfaces/IUniswapV3PoolDeployer.sol'; // 导入依赖
import './interfaces/IUniswapV3Factory.sol'; // 导入依赖
import './interfaces/IERC20Minimal.sol'; // 导入依赖
import './interfaces/callback/IUniswapV3MintCallback.sol'; // 导入依赖
import './interfaces/callback/IUniswapV3SwapCallback.sol'; // 导入依赖
import './interfaces/callback/IUniswapV3FlashCallback.sol'; // 导入依赖

contract UniswapV3Pool is IUniswapV3Pool, NoDelegateCall { // 开始块
    using LowGasSafeMath for uint256; // using 指令
    using LowGasSafeMath for int256; // using 指令
    using SafeCast for uint256; // using 指令
    using SafeCast for int256; // using 指令
    using Tick for mapping(int24 => Tick.Info); // using 指令
    using TickBitmap for mapping(int16 => uint256); // using 指令
    using Position for mapping(bytes32 => Position.Info); // using 指令
    using Position for Position.Info; // using 指令
    using Oracle for Oracle.Observation[65535]; // using 指令

    /// @inheritdoc IUniswapV3PoolImmutables
    address public immutable override factory; // 变量声明
    /// @inheritdoc IUniswapV3PoolImmutables
    address public immutable override token0; // 变量声明
    /// @inheritdoc IUniswapV3PoolImmutables
    address public immutable override token1; // 变量声明
    /// @inheritdoc IUniswapV3PoolImmutables
    uint24 public immutable override fee; // 语句

    /// @inheritdoc IUniswapV3PoolImmutables
    int24 public immutable override tickSpacing; // 语句

    /// @inheritdoc IUniswapV3PoolImmutables
    uint128 public immutable override maxLiquidityPerTick; // 语句

    struct Slot0 { // 开始块
        // the current price
        uint160 sqrtPriceX96; // 语句
        // the current tick
        int24 tick; // 语句
        // the most-recently updated index of the observations array
        uint16 observationIndex; // 语句
        // the current maximum number of observations that are being stored
        uint16 observationCardinality; // 语句
        // the next maximum number of observations to store, triggered in observations.write
        uint16 observationCardinalityNext; // 语句
        // the current protocol fee as a percentage of the swap fee taken on withdrawal
        // represented as an integer denominator (1/x)%
        uint8 feeProtocol; // 语句
        // whether the pool is locked
        bool unlocked; // 变量声明
    } // 结束块
    /// @inheritdoc IUniswapV3PoolState
    Slot0 public override slot0; // 语句

    /// @inheritdoc IUniswapV3PoolState
    uint256 public override feeGrowthGlobal0X128; // 语句
    /// @inheritdoc IUniswapV3PoolState
    uint256 public override feeGrowthGlobal1X128; // 语句

    // accumulated protocol fees in token0/token1 units
    struct ProtocolFees { // 开始块
        uint128 token0; // 语句
        uint128 token1; // 语句
    } // 结束块
    /// @inheritdoc IUniswapV3PoolState
    ProtocolFees public override protocolFees; // 语句

    /// @inheritdoc IUniswapV3PoolState
    uint128 public override liquidity; // 语句

    /// @inheritdoc IUniswapV3PoolState
    mapping(int24 => Tick.Info) public override ticks; // 变量声明
    /// @inheritdoc IUniswapV3PoolState
    mapping(int16 => uint256) public override tickBitmap; // 变量声明
    /// @inheritdoc IUniswapV3PoolState
    mapping(bytes32 => Position.Info) public override positions; // 变量声明
    /// @inheritdoc IUniswapV3PoolState
    Oracle.Observation[65535] public override observations; // 语句

    /// @dev Mutually exclusive reentrancy protection into the pool to/from a method. This method also prevents entrance
    /// to a function before the pool is initialized. The reentrancy guard is required throughout the contract because
    /// we use balance checks to determine the payment status of interactions such as mint, swap and flash.
    modifier lock() { // 开始块
        require(slot0.unlocked, 'LOK'); // require 条件
        slot0.unlocked = false; // 赋值或声明
        _; // 语句
        slot0.unlocked = true; // 赋值或声明
    } // 结束块

    /// @dev Prevents calling a function from anyone except the address returned by IUniswapV3Factory#owner()
    modifier onlyFactoryOwner() { // 开始块
        require(msg.sender == IUniswapV3Factory(factory).owner()); // require 条件
        _; // 语句
    } // 结束块

    constructor() { // 开始块
        int24 _tickSpacing; // 语句
        (factory, token0, token1, fee, _tickSpacing) = IUniswapV3PoolDeployer(msg.sender).parameters(); // 赋值或声明
        tickSpacing = _tickSpacing; // 赋值或声明

        maxLiquidityPerTick = Tick.tickSpacingToMaxLiquidityPerTick(_tickSpacing); // 赋值或声明
    } // 结束块

    /// @dev Common checks for valid tick inputs.
    function checkTicks(int24 tickLower, int24 tickUpper) private pure { // 开始块
        require(tickLower < tickUpper, 'TLU'); // require 条件
        require(tickLower >= TickMath.MIN_TICK, 'TLM'); // require 条件
        require(tickUpper <= TickMath.MAX_TICK, 'TUM'); // require 条件
    } // 结束块

    /// @dev Returns the block timestamp truncated to 32 bits, i.e. mod 2**32. This method is overridden in tests.
    function _blockTimestamp() internal view virtual returns (uint32) { // 开始块
        return uint32(block.timestamp); // truncation is desired
    } // 结束块

    /// @dev Get the pool's balance of token0
    /// @dev This function is gas optimized to avoid a redundant extcodesize check in addition to the returndatasize
    /// check
    function balance0() private view returns (uint256) { // 开始块
        (bool success, bytes memory data) = // 赋值或声明
            token0.staticcall(abi.encodeWithSelector(IERC20Minimal.balanceOf.selector, address(this))); // 语句
        require(success && data.length >= 32); // require 条件
        return abi.decode(data, (uint256)); // 返回语句
    } // 结束块

    /// @dev Get the pool's balance of token1
    /// @dev This function is gas optimized to avoid a redundant extcodesize check in addition to the returndatasize
    /// check
    function balance1() private view returns (uint256) { // 开始块
        (bool success, bytes memory data) = // 赋值或声明
            token1.staticcall(abi.encodeWithSelector(IERC20Minimal.balanceOf.selector, address(this))); // 语句
        require(success && data.length >= 32); // require 条件
        return abi.decode(data, (uint256)); // 返回语句
    } // 结束块

    /// @inheritdoc IUniswapV3PoolDerivedState
    function snapshotCumulativesInside(int24 tickLower, int24 tickUpper) // 函数声明
        external // 语句
        view // 语句
        override // 语句
        noDelegateCall // 语句
        returns ( // 语句
            int56 tickCumulativeInside, // 语句
            uint160 secondsPerLiquidityInsideX128, // 语句
            uint32 secondsInside // 语句
        ) // 语句
    { // 开始块
        checkTicks(tickLower, tickUpper); // 语句

        int56 tickCumulativeLower; // 语句
        int56 tickCumulativeUpper; // 语句
        uint160 secondsPerLiquidityOutsideLowerX128; // 语句
        uint160 secondsPerLiquidityOutsideUpperX128; // 语句
        uint32 secondsOutsideLower; // 语句
        uint32 secondsOutsideUpper; // 语句

        { // 开始块
            Tick.Info storage lower = ticks[tickLower]; // 赋值或声明
            Tick.Info storage upper = ticks[tickUpper]; // 赋值或声明
            bool initializedLower; // 变量声明
            (tickCumulativeLower, secondsPerLiquidityOutsideLowerX128, secondsOutsideLower, initializedLower) = ( // 赋值或声明
                lower.tickCumulativeOutside, // 语句
                lower.secondsPerLiquidityOutsideX128, // 语句
                lower.secondsOutside, // 语句
                lower.initialized // 语句
            ); // 语句
            require(initializedLower); // require 条件

            bool initializedUpper; // 变量声明
            (tickCumulativeUpper, secondsPerLiquidityOutsideUpperX128, secondsOutsideUpper, initializedUpper) = ( // 赋值或声明
                upper.tickCumulativeOutside, // 语句
                upper.secondsPerLiquidityOutsideX128, // 语句
                upper.secondsOutside, // 语句
                upper.initialized // 语句
            ); // 语句
            require(initializedUpper); // require 条件
        } // 结束块

        Slot0 memory _slot0 = slot0; // 赋值或声明

        if (_slot0.tick < tickLower) { // 开始块
            return ( // 返回语句
                tickCumulativeLower - tickCumulativeUpper, // 语句
                secondsPerLiquidityOutsideLowerX128 - secondsPerLiquidityOutsideUpperX128, // 语句
                secondsOutsideLower - secondsOutsideUpper // 语句
            ); // 语句
        } else if (_slot0.tick < tickUpper) { // 结束块
            uint32 time = _blockTimestamp(); // 赋值或声明
            (int56 tickCumulative, uint160 secondsPerLiquidityCumulativeX128) = // 赋值或声明
                observations.observeSingle( // 语句
                    time, // 语句
                    0, // 语句
                    _slot0.tick, // 语句
                    _slot0.observationIndex, // 语句
                    liquidity, // 语句
                    _slot0.observationCardinality // 语句
                ); // 语句
            return ( // 返回语句
                tickCumulative - tickCumulativeLower - tickCumulativeUpper, // 语句
                secondsPerLiquidityCumulativeX128 - // 语句
                    secondsPerLiquidityOutsideLowerX128 - // 语句
                    secondsPerLiquidityOutsideUpperX128, // 语句
                time - secondsOutsideLower - secondsOutsideUpper // 语句
            ); // 语句
        } else { // 结束块
            return ( // 返回语句
                tickCumulativeUpper - tickCumulativeLower, // 语句
                secondsPerLiquidityOutsideUpperX128 - secondsPerLiquidityOutsideLowerX128, // 语句
                secondsOutsideUpper - secondsOutsideLower // 语句
            ); // 语句
        } // 结束块
    } // 结束块

    /// @inheritdoc IUniswapV3PoolDerivedState
    function observe(uint32[] calldata secondsAgos) // 函数声明
        external // 语句
        view // 语句
        override // 语句
        noDelegateCall // 语句
        returns (int56[] memory tickCumulatives, uint160[] memory secondsPerLiquidityCumulativeX128s) // 语句
    { // 开始块
        return // 返回语句
            observations.observe( // 语句
                _blockTimestamp(), // 语句
                secondsAgos, // 语句
                slot0.tick, // 语句
                slot0.observationIndex, // 语句
                liquidity, // 语句
                slot0.observationCardinality // 语句
            ); // 语句
    } // 结束块

    /// @inheritdoc IUniswapV3PoolActions
    function increaseObservationCardinalityNext(uint16 observationCardinalityNext) // 函数声明
        external // 语句
        override // 语句
        lock // 语句
        noDelegateCall // 语句
    { // 开始块
        uint16 observationCardinalityNextOld = slot0.observationCardinalityNext; // for the event
        uint16 observationCardinalityNextNew = // 赋值或声明
            observations.grow(observationCardinalityNextOld, observationCardinalityNext); // 语句
        slot0.observationCardinalityNext = observationCardinalityNextNew; // 赋值或声明
        if (observationCardinalityNextOld != observationCardinalityNextNew) // if 分支
            emit IncreaseObservationCardinalityNext(observationCardinalityNextOld, observationCardinalityNextNew); // 事件触发
    } // 结束块

    /// @inheritdoc IUniswapV3PoolActions
    /// @dev not locked because it initializes unlocked
    function initialize(uint160 sqrtPriceX96) external override { // 开始块
        require(slot0.sqrtPriceX96 == 0, 'AI'); // require 条件

        int24 tick = TickMath.getTickAtSqrtRatio(sqrtPriceX96); // 赋值或声明

        (uint16 cardinality, uint16 cardinalityNext) = observations.initialize(_blockTimestamp()); // 赋值或声明

        slot0 = Slot0({ // 开始块
            sqrtPriceX96: sqrtPriceX96, // 语句
            tick: tick, // 语句
            observationIndex: 0, // 语句
            observationCardinality: cardinality, // 语句
            observationCardinalityNext: cardinalityNext, // 语句
            feeProtocol: 0, // 语句
            unlocked: true // 语句
        }); // 结束块

        emit Initialize(sqrtPriceX96, tick); // 事件触发
    } // 结束块

    struct ModifyPositionParams { // 开始块
        // the address that owns the position
        address owner; // 变量声明
        // the lower and upper tick of the position
        int24 tickLower; // 语句
        int24 tickUpper; // 语句
        // any change in liquidity
        int128 liquidityDelta; // 语句
    } // 结束块

    /// @dev Effect some changes to a position
    /// @param params the position details and the change to the position's liquidity to effect
    /// @return position a storage pointer referencing the position with the given owner and tick range
    /// @return amount0 the amount of token0 owed to the pool, negative if the pool should pay the recipient
    /// @return amount1 the amount of token1 owed to the pool, negative if the pool should pay the recipient
    function _modifyPosition(ModifyPositionParams memory params) // 函数声明
        private // 语句
        noDelegateCall // 语句
        returns ( // 语句
            Position.Info storage position, // 语句
            int256 amount0, // 语句
            int256 amount1 // 语句
        ) // 语句
    { // 开始块
        checkTicks(params.tickLower, params.tickUpper); // 语句

        Slot0 memory _slot0 = slot0; // SLOAD for gas optimization

        position = _updatePosition( // 赋值或声明
            params.owner, // 语句
            params.tickLower, // 语句
            params.tickUpper, // 语句
            params.liquidityDelta, // 语句
            _slot0.tick // 语句
        ); // 语句

        if (params.liquidityDelta != 0) { // 开始块
            if (_slot0.tick < params.tickLower) { // 开始块
                // current tick is below the passed range; liquidity can only become in range by crossing from left to
                // right, when we'll need _more_ token0 (it's becoming more valuable) so user must provide it
                amount0 = SqrtPriceMath.getAmount0Delta( // 赋值或声明
                    TickMath.getSqrtRatioAtTick(params.tickLower), // 语句
                    TickMath.getSqrtRatioAtTick(params.tickUpper), // 语句
                    params.liquidityDelta // 语句
                ); // 语句
            } else if (_slot0.tick < params.tickUpper) { // 结束块
                // current tick is inside the passed range
                uint128 liquidityBefore = liquidity; // SLOAD for gas optimization

                // write an oracle entry
                (slot0.observationIndex, slot0.observationCardinality) = observations.write( // 赋值或声明
                    _slot0.observationIndex, // 语句
                    _blockTimestamp(), // 语句
                    _slot0.tick, // 语句
                    liquidityBefore, // 语句
                    _slot0.observationCardinality, // 语句
                    _slot0.observationCardinalityNext // 语句
                ); // 语句

                amount0 = SqrtPriceMath.getAmount0Delta( // 赋值或声明
                    _slot0.sqrtPriceX96, // 语句
                    TickMath.getSqrtRatioAtTick(params.tickUpper), // 语句
                    params.liquidityDelta // 语句
                ); // 语句
                amount1 = SqrtPriceMath.getAmount1Delta( // 赋值或声明
                    TickMath.getSqrtRatioAtTick(params.tickLower), // 语句
                    _slot0.sqrtPriceX96, // 语句
                    params.liquidityDelta // 语句
                ); // 语句

                liquidity = LiquidityMath.addDelta(liquidityBefore, params.liquidityDelta); // 赋值或声明
            } else { // 结束块
                // current tick is above the passed range; liquidity can only become in range by crossing from right to
                // left, when we'll need _more_ token1 (it's becoming more valuable) so user must provide it
                amount1 = SqrtPriceMath.getAmount1Delta( // 赋值或声明
                    TickMath.getSqrtRatioAtTick(params.tickLower), // 语句
                    TickMath.getSqrtRatioAtTick(params.tickUpper), // 语句
                    params.liquidityDelta // 语句
                ); // 语句
            } // 结束块
        } // 结束块
    } // 结束块

    /// @dev Gets and updates a position with the given liquidity delta
    /// @param owner the owner of the position
    /// @param tickLower the lower tick of the position's tick range
    /// @param tickUpper the upper tick of the position's tick range
    /// @param tick the current tick, passed to avoid sloads
    function _updatePosition( // 函数声明
        address owner, // 变量声明
        int24 tickLower, // 语句
        int24 tickUpper, // 语句
        int128 liquidityDelta, // 语句
        int24 tick // 语句
    ) private returns (Position.Info storage position) { // 开始块
        position = positions.get(owner, tickLower, tickUpper); // 赋值或声明

        uint256 _feeGrowthGlobal0X128 = feeGrowthGlobal0X128; // SLOAD for gas optimization
        uint256 _feeGrowthGlobal1X128 = feeGrowthGlobal1X128; // SLOAD for gas optimization

        // if we need to update the ticks, do it
        bool flippedLower; // 变量声明
        bool flippedUpper; // 变量声明
        if (liquidityDelta != 0) { // 开始块
            uint32 time = _blockTimestamp(); // 赋值或声明
            (int56 tickCumulative, uint160 secondsPerLiquidityCumulativeX128) = // 赋值或声明
                observations.observeSingle( // 语句
                    time, // 语句
                    0, // 语句
                    slot0.tick, // 语句
                    slot0.observationIndex, // 语句
                    liquidity, // 语句
                    slot0.observationCardinality // 语句
                ); // 语句

            flippedLower = ticks.update( // 赋值或声明
                tickLower, // 语句
                tick, // 语句
                liquidityDelta, // 语句
                _feeGrowthGlobal0X128, // 语句
                _feeGrowthGlobal1X128, // 语句
                secondsPerLiquidityCumulativeX128, // 语句
                tickCumulative, // 语句
                time, // 语句
                false, // 语句
                maxLiquidityPerTick // 语句
            ); // 语句
            flippedUpper = ticks.update( // 赋值或声明
                tickUpper, // 语句
                tick, // 语句
                liquidityDelta, // 语句
                _feeGrowthGlobal0X128, // 语句
                _feeGrowthGlobal1X128, // 语句
                secondsPerLiquidityCumulativeX128, // 语句
                tickCumulative, // 语句
                time, // 语句
                true, // 语句
                maxLiquidityPerTick // 语句
            ); // 语句

            if (flippedLower) { // 开始块
                tickBitmap.flipTick(tickLower, tickSpacing); // 语句
            } // 结束块
            if (flippedUpper) { // 开始块
                tickBitmap.flipTick(tickUpper, tickSpacing); // 语句
            } // 结束块
        } // 结束块

        (uint256 feeGrowthInside0X128, uint256 feeGrowthInside1X128) = // 赋值或声明
            ticks.getFeeGrowthInside(tickLower, tickUpper, tick, _feeGrowthGlobal0X128, _feeGrowthGlobal1X128); // 语句

        position.update(liquidityDelta, feeGrowthInside0X128, feeGrowthInside1X128); // 语句

        // clear any tick data that is no longer needed
        if (liquidityDelta < 0) { // 开始块
            if (flippedLower) { // 开始块
                ticks.clear(tickLower); // 语句
            } // 结束块
            if (flippedUpper) { // 开始块
                ticks.clear(tickUpper); // 语句
            } // 结束块
        } // 结束块
    } // 结束块

    /// @inheritdoc IUniswapV3PoolActions
    /// @dev noDelegateCall is applied indirectly via _modifyPosition
    function mint( // 函数声明
        address recipient, // 变量声明
        int24 tickLower, // 语句
        int24 tickUpper, // 语句
        uint128 amount, // 语句
        bytes calldata data // 变量声明
    ) external override lock returns (uint256 amount0, uint256 amount1) { // 开始块
        require(amount > 0); // require 条件
        (, int256 amount0Int, int256 amount1Int) = // 赋值或声明
            _modifyPosition( // 语句
                ModifyPositionParams({ // 开始块
                    owner: recipient, // 语句
                    tickLower: tickLower, // 语句
                    tickUpper: tickUpper, // 语句
                    liquidityDelta: int256(amount).toInt128() // 语句
                }) // 结束块
            ); // 语句

        amount0 = uint256(amount0Int); // 赋值或声明
        amount1 = uint256(amount1Int); // 赋值或声明

        uint256 balance0Before; // 语句
        uint256 balance1Before; // 语句
        if (amount0 > 0) balance0Before = balance0(); // if 分支
        if (amount1 > 0) balance1Before = balance1(); // if 分支
        IUniswapV3MintCallback(msg.sender).uniswapV3MintCallback(amount0, amount1, data); // 语句
        if (amount0 > 0) require(balance0Before.add(amount0) <= balance0(), 'M0'); // if 分支
        if (amount1 > 0) require(balance1Before.add(amount1) <= balance1(), 'M1'); // if 分支

        emit Mint(msg.sender, recipient, tickLower, tickUpper, amount, amount0, amount1); // 事件触发
    } // 结束块

    /// @inheritdoc IUniswapV3PoolActions
    function collect( // 函数声明
        address recipient, // 变量声明
        int24 tickLower, // 语句
        int24 tickUpper, // 语句
        uint128 amount0Requested, // 语句
        uint128 amount1Requested // 语句
    ) external override lock returns (uint128 amount0, uint128 amount1) { // 开始块
        // we don't need to checkTicks here, because invalid positions will never have non-zero tokensOwed{0,1}
        Position.Info storage position = positions.get(msg.sender, tickLower, tickUpper); // 赋值或声明

        amount0 = amount0Requested > position.tokensOwed0 ? position.tokensOwed0 : amount0Requested; // 赋值或声明
        amount1 = amount1Requested > position.tokensOwed1 ? position.tokensOwed1 : amount1Requested; // 赋值或声明

        if (amount0 > 0) { // 开始块
            position.tokensOwed0 -= amount0; // 赋值或声明
            TransferHelper.safeTransfer(token0, recipient, amount0); // 语句
        } // 结束块
        if (amount1 > 0) { // 开始块
            position.tokensOwed1 -= amount1; // 赋值或声明
            TransferHelper.safeTransfer(token1, recipient, amount1); // 语句
        } // 结束块

        emit Collect(msg.sender, recipient, tickLower, tickUpper, amount0, amount1); // 事件触发
    } // 结束块

    /// @inheritdoc IUniswapV3PoolActions
    /// @dev noDelegateCall is applied indirectly via _modifyPosition
    function burn( // 函数声明
        int24 tickLower, // 语句
        int24 tickUpper, // 语句
        uint128 amount // 语句
    ) external override lock returns (uint256 amount0, uint256 amount1) { // 开始块
        (Position.Info storage position, int256 amount0Int, int256 amount1Int) = // 赋值或声明
            _modifyPosition( // 语句
                ModifyPositionParams({ // 开始块
                    owner: msg.sender, // 语句
                    tickLower: tickLower, // 语句
                    tickUpper: tickUpper, // 语句
                    liquidityDelta: -int256(amount).toInt128() // 语句
                }) // 结束块
            ); // 语句

        amount0 = uint256(-amount0Int); // 赋值或声明
        amount1 = uint256(-amount1Int); // 赋值或声明

        if (amount0 > 0 || amount1 > 0) { // 开始块
            (position.tokensOwed0, position.tokensOwed1) = ( // 赋值或声明
                position.tokensOwed0 + uint128(amount0), // 语句
                position.tokensOwed1 + uint128(amount1) // 语句
            ); // 语句
        } // 结束块

        emit Burn(msg.sender, tickLower, tickUpper, amount, amount0, amount1); // 事件触发
    } // 结束块

    struct SwapCache { // 开始块
        // the protocol fee for the input token
        uint8 feeProtocol; // 语句
        // liquidity at the beginning of the swap
        uint128 liquidityStart; // 语句
        // the timestamp of the current block
        uint32 blockTimestamp; // 语句
        // the current value of the tick accumulator, computed only if we cross an initialized tick
        int56 tickCumulative; // 语句
        // the current value of seconds per liquidity accumulator, computed only if we cross an initialized tick
        uint160 secondsPerLiquidityCumulativeX128; // 语句
        // whether we've computed and cached the above two accumulators
        bool computedLatestObservation; // 变量声明
    } // 结束块

    // the top level state of the swap, the results of which are recorded in storage at the end
    struct SwapState { // 开始块
        // the amount remaining to be swapped in/out of the input/output asset
        int256 amountSpecifiedRemaining; // 语句
        // the amount already swapped out/in of the output/input asset
        int256 amountCalculated; // 语句
        // current sqrt(price)
        uint160 sqrtPriceX96; // 语句
        // the tick associated with the current price
        int24 tick; // 语句
        // the global fee growth of the input token
        uint256 feeGrowthGlobalX128; // 语句
        // amount of input token paid as protocol fee
        uint128 protocolFee; // 语句
        // the current liquidity in range
        uint128 liquidity; // 语句
    } // 结束块

    struct StepComputations { // 开始块
        // the price at the beginning of the step
        uint160 sqrtPriceStartX96; // 语句
        // the next tick to swap to from the current tick in the swap direction
        int24 tickNext; // 语句
        // whether tickNext is initialized or not
        bool initialized; // 变量声明
        // sqrt(price) for the next tick (1/0)
        uint160 sqrtPriceNextX96; // 语句
        // how much is being swapped in in this step
        uint256 amountIn; // 语句
        // how much is being swapped out
        uint256 amountOut; // 语句
        // how much fee is being paid in
        uint256 feeAmount; // 语句
    } // 结束块

    /// @inheritdoc IUniswapV3PoolActions
    function swap( // 函数声明
        address recipient, // 变量声明
        bool zeroForOne, // 变量声明
        int256 amountSpecified, // 语句
        uint160 sqrtPriceLimitX96, // 语句
        bytes calldata data // 变量声明
    ) external override noDelegateCall returns (int256 amount0, int256 amount1) { // 开始块
        require(amountSpecified != 0, 'AS'); // require 条件

        Slot0 memory slot0Start = slot0; // 赋值或声明

        require(slot0Start.unlocked, 'LOK'); // require 条件
        require( // require 条件
            zeroForOne // 语句
                ? sqrtPriceLimitX96 < slot0Start.sqrtPriceX96 && sqrtPriceLimitX96 > TickMath.MIN_SQRT_RATIO // 语句
                : sqrtPriceLimitX96 > slot0Start.sqrtPriceX96 && sqrtPriceLimitX96 < TickMath.MAX_SQRT_RATIO, // 语句
            'SPL' // 语句
        ); // 语句

        slot0.unlocked = false; // 赋值或声明

        SwapCache memory cache = // 赋值或声明
            SwapCache({ // 开始块
                liquidityStart: liquidity, // 语句
                blockTimestamp: _blockTimestamp(), // 语句
                feeProtocol: zeroForOne ? (slot0Start.feeProtocol % 16) : (slot0Start.feeProtocol >> 4), // 语句
                secondsPerLiquidityCumulativeX128: 0, // 语句
                tickCumulative: 0, // 语句
                computedLatestObservation: false // 语句
            }); // 结束块

        bool exactInput = amountSpecified > 0; // 变量声明

        SwapState memory state = // 赋值或声明
            SwapState({ // 开始块
                amountSpecifiedRemaining: amountSpecified, // 语句
                amountCalculated: 0, // 语句
                sqrtPriceX96: slot0Start.sqrtPriceX96, // 语句
                tick: slot0Start.tick, // 语句
                feeGrowthGlobalX128: zeroForOne ? feeGrowthGlobal0X128 : feeGrowthGlobal1X128, // 语句
                protocolFee: 0, // 语句
                liquidity: cache.liquidityStart // 语句
            }); // 结束块

        // continue swapping as long as we haven't used the entire input/output and haven't reached the price limit
        while (state.amountSpecifiedRemaining != 0 && state.sqrtPriceX96 != sqrtPriceLimitX96) { // 开始块
            StepComputations memory step; // 语句

            step.sqrtPriceStartX96 = state.sqrtPriceX96; // 赋值或声明

            (step.tickNext, step.initialized) = tickBitmap.nextInitializedTickWithinOneWord( // 赋值或声明
                state.tick, // 语句
                tickSpacing, // 语句
                zeroForOne // 语句
            ); // 语句

            // ensure that we do not overshoot the min/max tick, as the tick bitmap is not aware of these bounds
            if (step.tickNext < TickMath.MIN_TICK) { // 开始块
                step.tickNext = TickMath.MIN_TICK; // 赋值或声明
            } else if (step.tickNext > TickMath.MAX_TICK) { // 结束块
                step.tickNext = TickMath.MAX_TICK; // 赋值或声明
            } // 结束块

            // get the price for the next tick
            step.sqrtPriceNextX96 = TickMath.getSqrtRatioAtTick(step.tickNext); // 赋值或声明

            // compute values to swap to the target tick, price limit, or point where input/output amount is exhausted
            (state.sqrtPriceX96, step.amountIn, step.amountOut, step.feeAmount) = SwapMath.computeSwapStep( // 赋值或声明
                state.sqrtPriceX96, // 语句
                (zeroForOne ? step.sqrtPriceNextX96 < sqrtPriceLimitX96 : step.sqrtPriceNextX96 > sqrtPriceLimitX96) // 语句
                    ? sqrtPriceLimitX96 // 语句
                    : step.sqrtPriceNextX96, // 语句
                state.liquidity, // 语句
                state.amountSpecifiedRemaining, // 语句
                fee // 语句
            ); // 语句

            if (exactInput) { // 开始块
                state.amountSpecifiedRemaining -= (step.amountIn + step.feeAmount).toInt256(); // 赋值或声明
                state.amountCalculated = state.amountCalculated.sub(step.amountOut.toInt256()); // 赋值或声明
            } else { // 结束块
                state.amountSpecifiedRemaining += step.amountOut.toInt256(); // 赋值或声明
                state.amountCalculated = state.amountCalculated.add((step.amountIn + step.feeAmount).toInt256()); // 赋值或声明
            } // 结束块

            // if the protocol fee is on, calculate how much is owed, decrement feeAmount, and increment protocolFee
            if (cache.feeProtocol > 0) { // 开始块
                uint256 delta = step.feeAmount / cache.feeProtocol; // 赋值或声明
                step.feeAmount -= delta; // 赋值或声明
                state.protocolFee += uint128(delta); // 赋值或声明
            } // 结束块

            // update global fee tracker
            if (state.liquidity > 0) // if 分支
                state.feeGrowthGlobalX128 += FullMath.mulDiv(step.feeAmount, FixedPoint128.Q128, state.liquidity); // 赋值或声明

            // shift tick if we reached the next price
            if (state.sqrtPriceX96 == step.sqrtPriceNextX96) { // 开始块
                // if the tick is initialized, run the tick transition
                if (step.initialized) { // 开始块
                    // check for the placeholder value, which we replace with the actual value the first time the swap
                    // crosses an initialized tick
                    if (!cache.computedLatestObservation) { // 开始块
                        (cache.tickCumulative, cache.secondsPerLiquidityCumulativeX128) = observations.observeSingle( // 赋值或声明
                            cache.blockTimestamp, // 语句
                            0, // 语句
                            slot0Start.tick, // 语句
                            slot0Start.observationIndex, // 语句
                            cache.liquidityStart, // 语句
                            slot0Start.observationCardinality // 语句
                        ); // 语句
                        cache.computedLatestObservation = true; // 赋值或声明
                    } // 结束块
                    int128 liquidityNet = // 赋值或声明
                        ticks.cross( // 语句
                            step.tickNext, // 语句
                            (zeroForOne ? state.feeGrowthGlobalX128 : feeGrowthGlobal0X128), // 语句
                            (zeroForOne ? feeGrowthGlobal1X128 : state.feeGrowthGlobalX128), // 语句
                            cache.secondsPerLiquidityCumulativeX128, // 语句
                            cache.tickCumulative, // 语句
                            cache.blockTimestamp // 语句
                        ); // 语句
                    // if we're moving leftward, we interpret liquidityNet as the opposite sign
                    // safe because liquidityNet cannot be type(int128).min
                    if (zeroForOne) liquidityNet = -liquidityNet; // if 分支

                    state.liquidity = LiquidityMath.addDelta(state.liquidity, liquidityNet); // 赋值或声明
                } // 结束块

                state.tick = zeroForOne ? step.tickNext - 1 : step.tickNext; // 赋值或声明
            } else if (state.sqrtPriceX96 != step.sqrtPriceStartX96) { // 结束块
                // recompute unless we're on a lower tick boundary (i.e. already transitioned ticks), and haven't moved
                state.tick = TickMath.getTickAtSqrtRatio(state.sqrtPriceX96); // 赋值或声明
            } // 结束块
        } // 结束块

        // update tick and write an oracle entry if the tick change
        if (state.tick != slot0Start.tick) { // 开始块
            (uint16 observationIndex, uint16 observationCardinality) = // 赋值或声明
                observations.write( // 语句
                    slot0Start.observationIndex, // 语句
                    cache.blockTimestamp, // 语句
                    slot0Start.tick, // 语句
                    cache.liquidityStart, // 语句
                    slot0Start.observationCardinality, // 语句
                    slot0Start.observationCardinalityNext // 语句
                ); // 语句
            (slot0.sqrtPriceX96, slot0.tick, slot0.observationIndex, slot0.observationCardinality) = ( // 赋值或声明
                state.sqrtPriceX96, // 语句
                state.tick, // 语句
                observationIndex, // 语句
                observationCardinality // 语句
            ); // 语句
        } else { // 结束块
            // otherwise just update the price
            slot0.sqrtPriceX96 = state.sqrtPriceX96; // 赋值或声明
        } // 结束块

        // update liquidity if it changed
        if (cache.liquidityStart != state.liquidity) liquidity = state.liquidity; // if 分支

        // update fee growth global and, if necessary, protocol fees
        // overflow is acceptable, protocol has to withdraw before it hits type(uint128).max fees
        if (zeroForOne) { // 开始块
            feeGrowthGlobal0X128 = state.feeGrowthGlobalX128; // 赋值或声明
            if (state.protocolFee > 0) protocolFees.token0 += state.protocolFee; // if 分支
        } else { // 结束块
            feeGrowthGlobal1X128 = state.feeGrowthGlobalX128; // 赋值或声明
            if (state.protocolFee > 0) protocolFees.token1 += state.protocolFee; // if 分支
        } // 结束块

        (amount0, amount1) = zeroForOne == exactInput // 赋值或声明
            ? (amountSpecified - state.amountSpecifiedRemaining, state.amountCalculated) // 语句
            : (state.amountCalculated, amountSpecified - state.amountSpecifiedRemaining); // 语句

        // do the transfers and collect payment
        if (zeroForOne) { // 开始块
            if (amount1 < 0) TransferHelper.safeTransfer(token1, recipient, uint256(-amount1)); // if 分支

            uint256 balance0Before = balance0(); // 赋值或声明
            IUniswapV3SwapCallback(msg.sender).uniswapV3SwapCallback(amount0, amount1, data); // 语句
            require(balance0Before.add(uint256(amount0)) <= balance0(), 'IIA'); // require 条件
        } else { // 结束块
            if (amount0 < 0) TransferHelper.safeTransfer(token0, recipient, uint256(-amount0)); // if 分支

            uint256 balance1Before = balance1(); // 赋值或声明
            IUniswapV3SwapCallback(msg.sender).uniswapV3SwapCallback(amount0, amount1, data); // 语句
            require(balance1Before.add(uint256(amount1)) <= balance1(), 'IIA'); // require 条件
        } // 结束块

        emit Swap(msg.sender, recipient, amount0, amount1, state.sqrtPriceX96, state.liquidity, state.tick); // 事件触发
        slot0.unlocked = true; // 赋值或声明
    } // 结束块

    /// @inheritdoc IUniswapV3PoolActions
    function flash( // 函数声明
        address recipient, // 变量声明
        uint256 amount0, // 语句
        uint256 amount1, // 语句
        bytes calldata data // 变量声明
    ) external override lock noDelegateCall { // 开始块
        uint128 _liquidity = liquidity; // 赋值或声明
        require(_liquidity > 0, 'L'); // require 条件

        uint256 fee0 = FullMath.mulDivRoundingUp(amount0, fee, 1e6); // 赋值或声明
        uint256 fee1 = FullMath.mulDivRoundingUp(amount1, fee, 1e6); // 赋值或声明
        uint256 balance0Before = balance0(); // 赋值或声明
        uint256 balance1Before = balance1(); // 赋值或声明

        if (amount0 > 0) TransferHelper.safeTransfer(token0, recipient, amount0); // if 分支
        if (amount1 > 0) TransferHelper.safeTransfer(token1, recipient, amount1); // if 分支

        IUniswapV3FlashCallback(msg.sender).uniswapV3FlashCallback(fee0, fee1, data); // 语句

        uint256 balance0After = balance0(); // 赋值或声明
        uint256 balance1After = balance1(); // 赋值或声明

        require(balance0Before.add(fee0) <= balance0After, 'F0'); // require 条件
        require(balance1Before.add(fee1) <= balance1After, 'F1'); // require 条件

        // sub is safe because we know balanceAfter is gt balanceBefore by at least fee
        uint256 paid0 = balance0After - balance0Before; // 赋值或声明
        uint256 paid1 = balance1After - balance1Before; // 赋值或声明

        if (paid0 > 0) { // 开始块
            uint8 feeProtocol0 = slot0.feeProtocol % 16; // 赋值或声明
            uint256 fees0 = feeProtocol0 == 0 ? 0 : paid0 / feeProtocol0; // 赋值或声明
            if (uint128(fees0) > 0) protocolFees.token0 += uint128(fees0); // if 分支
            feeGrowthGlobal0X128 += FullMath.mulDiv(paid0 - fees0, FixedPoint128.Q128, _liquidity); // 赋值或声明
        } // 结束块
        if (paid1 > 0) { // 开始块
            uint8 feeProtocol1 = slot0.feeProtocol >> 4; // 赋值或声明
            uint256 fees1 = feeProtocol1 == 0 ? 0 : paid1 / feeProtocol1; // 赋值或声明
            if (uint128(fees1) > 0) protocolFees.token1 += uint128(fees1); // if 分支
            feeGrowthGlobal1X128 += FullMath.mulDiv(paid1 - fees1, FixedPoint128.Q128, _liquidity); // 赋值或声明
        } // 结束块

        emit Flash(msg.sender, recipient, amount0, amount1, paid0, paid1); // 事件触发
    } // 结束块

    /// @inheritdoc IUniswapV3PoolOwnerActions
    function setFeeProtocol(uint8 feeProtocol0, uint8 feeProtocol1) external override lock onlyFactoryOwner { // 开始块
        require( // require 条件
            (feeProtocol0 == 0 || (feeProtocol0 >= 4 && feeProtocol0 <= 10)) && // 赋值或声明
                (feeProtocol1 == 0 || (feeProtocol1 >= 4 && feeProtocol1 <= 10)) // 赋值或声明
        ); // 语句
        uint8 feeProtocolOld = slot0.feeProtocol; // 赋值或声明
        slot0.feeProtocol = feeProtocol0 + (feeProtocol1 << 4); // 赋值或声明
        emit SetFeeProtocol(feeProtocolOld % 16, feeProtocolOld >> 4, feeProtocol0, feeProtocol1); // 事件触发
    } // 结束块

    /// @inheritdoc IUniswapV3PoolOwnerActions
    function collectProtocol( // 函数声明
        address recipient, // 变量声明
        uint128 amount0Requested, // 语句
        uint128 amount1Requested // 语句
    ) external override lock onlyFactoryOwner returns (uint128 amount0, uint128 amount1) { // 开始块
        amount0 = amount0Requested > protocolFees.token0 ? protocolFees.token0 : amount0Requested; // 赋值或声明
        amount1 = amount1Requested > protocolFees.token1 ? protocolFees.token1 : amount1Requested; // 赋值或声明

        if (amount0 > 0) { // 开始块
            if (amount0 == protocolFees.token0) amount0--; // ensure that the slot is not cleared, for gas savings
            protocolFees.token0 -= amount0; // 赋值或声明
            TransferHelper.safeTransfer(token0, recipient, amount0); // 语句
        } // 结束块
        if (amount1 > 0) { // 开始块
            if (amount1 == protocolFees.token1) amount1--; // ensure that the slot is not cleared, for gas savings
            protocolFees.token1 -= amount1; // 赋值或声明
            TransferHelper.safeTransfer(token1, recipient, amount1); // 语句
        } // 结束块

        emit CollectProtocol(msg.sender, recipient, amount0, amount1); // 事件触发
    } // 结束块
} // 结束块

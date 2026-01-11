// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity =0.7.6; // 编译器版本声明
pragma abicoder v2; // 编译器版本声明

import '../core/interfaces/IUniswapV3Pool.sol'; // 导入依赖
import '../core/libraries/FixedPoint128.sol'; // 导入依赖
import '../core/libraries/FullMath.sol'; // 导入依赖

import './interfaces/INonfungiblePositionManager.sol'; // 导入依赖
import './interfaces/INonfungibleTokenPositionDescriptor.sol'; // 导入依赖
import './libraries/PositionKey.sol'; // 导入依赖
import './libraries/PoolAddress.sol'; // 导入依赖
import './base/LiquidityManagement.sol'; // 导入依赖
import './base/PeripheryImmutableState.sol'; // 导入依赖
import './base/Multicall.sol'; // 导入依赖
import './base/ERC721Permit.sol'; // 导入依赖
import './base/PeripheryValidation.sol'; // 导入依赖
import './base/SelfPermit.sol'; // 导入依赖
import './base/PoolInitializer.sol'; // 导入依赖

/// @title NFT positions
/// @notice Wraps Uniswap V3 positions in the ERC721 non-fungible token interface
contract NonfungiblePositionManager is // 类型声明
    INonfungiblePositionManager, // 语句
    Multicall, // 语句
    ERC721Permit, // 语句
    PeripheryImmutableState, // 语句
    PoolInitializer, // 语句
    LiquidityManagement, // 语句
    PeripheryValidation, // 语句
    SelfPermit // 语句
{ // 开始块
    // details about the uniswap position
    struct Position { // 开始块
        // the nonce for permits
        uint96 nonce; // 语句
        // the address that is approved for spending this token
        address operator; // 变量声明
        // the ID of the pool with which this token is connected
        uint80 poolId; // 语句
        // the tick range of the position
        int24 tickLower; // 语句
        int24 tickUpper; // 语句
        // the liquidity of the position
        uint128 liquidity; // 语句
        // the fee growth of the aggregate position as of the last action on the individual position
        uint256 feeGrowthInside0LastX128; // 语句
        uint256 feeGrowthInside1LastX128; // 语句
        // how many uncollected tokens are owed to the position, as of the last computation
        uint128 tokensOwed0; // 语句
        uint128 tokensOwed1; // 语句
    } // 结束块

    /// @dev IDs of pools assigned by this contract
    mapping(address => uint80) private _poolIds; // 变量声明

    /// @dev Pool keys by pool ID, to save on SSTOREs for position data
    mapping(uint80 => PoolAddress.PoolKey) private _poolIdToPoolKey; // 变量声明

    /// @dev The token ID position data
    mapping(uint256 => Position) private _positions; // 变量声明

    /// @dev The ID of the next token that will be minted. Skips 0
    uint176 private _nextId = 1; // 赋值或声明
    /// @dev The ID of the next pool that is used for the first time. Skips 0
    uint80 private _nextPoolId = 1; // 赋值或声明

    /// @dev The address of the token descriptor contract, which handles generating token URIs for position tokens
    address private immutable _tokenDescriptor; // 变量声明

    constructor( // 构造函数声明
        address _factory, // 变量声明
        address _WETH9, // 变量声明
        address _tokenDescriptor_ // 变量声明
    ) ERC721Permit('Uniswap V3 Positions NFT-V1', 'UNI-V3-POS', '1') PeripheryImmutableState(_factory, _WETH9) { // 开始块
        _tokenDescriptor = _tokenDescriptor_; // 赋值或声明
    } // 结束块

    /// @inheritdoc INonfungiblePositionManager
    function positions(uint256 tokenId) // 函数声明
        external // 语句
        view // 语句
        override // 语句
        returns ( // 语句
            uint96 nonce, // 语句
            address operator, // 变量声明
            address token0, // 变量声明
            address token1, // 变量声明
            uint24 fee, // 语句
            int24 tickLower, // 语句
            int24 tickUpper, // 语句
            uint128 liquidity, // 语句
            uint256 feeGrowthInside0LastX128, // 语句
            uint256 feeGrowthInside1LastX128, // 语句
            uint128 tokensOwed0, // 语句
            uint128 tokensOwed1 // 语句
        ) // 语句
    { // 开始块
        Position memory position = _positions[tokenId]; // 赋值或声明
        require(position.poolId != 0, 'Invalid token ID'); // require 条件
        PoolAddress.PoolKey memory poolKey = _poolIdToPoolKey[position.poolId]; // 赋值或声明
        return ( // 返回语句
            position.nonce, // 语句
            position.operator, // 语句
            poolKey.token0, // 语句
            poolKey.token1, // 语句
            poolKey.fee, // 语句
            position.tickLower, // 语句
            position.tickUpper, // 语句
            position.liquidity, // 语句
            position.feeGrowthInside0LastX128, // 语句
            position.feeGrowthInside1LastX128, // 语句
            position.tokensOwed0, // 语句
            position.tokensOwed1 // 语句
        ); // 语句
    } // 结束块

    /// @dev Caches a pool key
    function cachePoolKey(address pool, PoolAddress.PoolKey memory poolKey) private returns (uint80 poolId) { // 开始块
        poolId = _poolIds[pool]; // 赋值或声明
        if (poolId == 0) { // 开始块
            _poolIds[pool] = (poolId = _nextPoolId++); // 赋值或声明
            _poolIdToPoolKey[poolId] = poolKey; // 赋值或声明
        } // 结束块
    } // 结束块

    /// @inheritdoc INonfungiblePositionManager
    function mint(MintParams calldata params) // 函数声明
        external // 语句
        payable // 语句
        override // 语句
        checkDeadline(params.deadline) // 语句
        returns ( // 语句
            uint256 tokenId, // 语句
            uint128 liquidity, // 语句
            uint256 amount0, // 语句
            uint256 amount1 // 语句
        ) // 语句
    { // 开始块
        IUniswapV3Pool pool; // 语句
        (liquidity, amount0, amount1, pool) = addLiquidity( // 赋值或声明
            AddLiquidityParams({ // 开始块
                token0: params.token0, // 语句
                token1: params.token1, // 语句
                fee: params.fee, // 语句
                recipient: address(this), // 语句
                tickLower: params.tickLower, // 语句
                tickUpper: params.tickUpper, // 语句
                amount0Desired: params.amount0Desired, // 语句
                amount1Desired: params.amount1Desired, // 语句
                amount0Min: params.amount0Min, // 语句
                amount1Min: params.amount1Min // 语句
            }) // 结束块
        ); // 语句

        _mint(params.recipient, (tokenId = _nextId++)); // 赋值或声明

        bytes32 positionKey = PositionKey.compute(address(this), params.tickLower, params.tickUpper); // 赋值或声明
        (, uint256 feeGrowthInside0LastX128, uint256 feeGrowthInside1LastX128, , ) = pool.positions(positionKey); // 赋值或声明

        // idempotent set
        uint80 poolId = // 赋值或声明
            cachePoolKey( // 语句
                address(pool), // 变量声明
                PoolAddress.PoolKey({token0: params.token0, token1: params.token1, fee: params.fee}) // 语句
            ); // 语句

        _positions[tokenId] = Position({ // 开始块
            nonce: 0, // 语句
            operator: address(0), // 语句
            poolId: poolId, // 语句
            tickLower: params.tickLower, // 语句
            tickUpper: params.tickUpper, // 语句
            liquidity: liquidity, // 语句
            feeGrowthInside0LastX128: feeGrowthInside0LastX128, // 语句
            feeGrowthInside1LastX128: feeGrowthInside1LastX128, // 语句
            tokensOwed0: 0, // 语句
            tokensOwed1: 0 // 语句
        }); // 结束块

        emit IncreaseLiquidity(tokenId, liquidity, amount0, amount1); // 事件触发
    } // 结束块

    modifier isAuthorizedForToken(uint256 tokenId) { // 开始块
        require(_isApprovedOrOwner(msg.sender, tokenId), 'Not approved'); // require 条件
        _; // 语句
    } // 结束块

    function tokenURI(uint256 tokenId) public view override(ERC721, IERC721Metadata) returns (string memory) { // 开始块
        require(_exists(tokenId)); // require 条件
        return INonfungibleTokenPositionDescriptor(_tokenDescriptor).tokenURI(this, tokenId); // 返回语句
    } // 结束块

    // save bytecode by removing implementation of unused method
    function baseURI() public pure override returns (string memory) {} // 函数声明

    /// @inheritdoc INonfungiblePositionManager
    function increaseLiquidity(IncreaseLiquidityParams calldata params) // 函数声明
        external // 语句
        payable // 语句
        override // 语句
        checkDeadline(params.deadline) // 语句
        returns ( // 语句
            uint128 liquidity, // 语句
            uint256 amount0, // 语句
            uint256 amount1 // 语句
        ) // 语句
    { // 开始块
        Position storage position = _positions[params.tokenId]; // 赋值或声明

        PoolAddress.PoolKey memory poolKey = _poolIdToPoolKey[position.poolId]; // 赋值或声明

        IUniswapV3Pool pool; // 语句
        (liquidity, amount0, amount1, pool) = addLiquidity( // 赋值或声明
            AddLiquidityParams({ // 开始块
                token0: poolKey.token0, // 语句
                token1: poolKey.token1, // 语句
                fee: poolKey.fee, // 语句
                tickLower: position.tickLower, // 语句
                tickUpper: position.tickUpper, // 语句
                amount0Desired: params.amount0Desired, // 语句
                amount1Desired: params.amount1Desired, // 语句
                amount0Min: params.amount0Min, // 语句
                amount1Min: params.amount1Min, // 语句
                recipient: address(this) // 语句
            }) // 结束块
        ); // 语句

        bytes32 positionKey = PositionKey.compute(address(this), position.tickLower, position.tickUpper); // 赋值或声明

        // this is now updated to the current transaction
        (, uint256 feeGrowthInside0LastX128, uint256 feeGrowthInside1LastX128, , ) = pool.positions(positionKey); // 赋值或声明

        position.tokensOwed0 += uint128( // 赋值或声明
            FullMath.mulDiv( // 语句
                feeGrowthInside0LastX128 - position.feeGrowthInside0LastX128, // 语句
                position.liquidity, // 语句
                FixedPoint128.Q128 // 语句
            ) // 语句
        ); // 语句
        position.tokensOwed1 += uint128( // 赋值或声明
            FullMath.mulDiv( // 语句
                feeGrowthInside1LastX128 - position.feeGrowthInside1LastX128, // 语句
                position.liquidity, // 语句
                FixedPoint128.Q128 // 语句
            ) // 语句
        ); // 语句

        position.feeGrowthInside0LastX128 = feeGrowthInside0LastX128; // 赋值或声明
        position.feeGrowthInside1LastX128 = feeGrowthInside1LastX128; // 赋值或声明
        position.liquidity += liquidity; // 赋值或声明

        emit IncreaseLiquidity(params.tokenId, liquidity, amount0, amount1); // 事件触发
    } // 结束块

    /// @inheritdoc INonfungiblePositionManager
    function decreaseLiquidity(DecreaseLiquidityParams calldata params) // 函数声明
        external // 语句
        payable // 语句
        override // 语句
        isAuthorizedForToken(params.tokenId) // 语句
        checkDeadline(params.deadline) // 语句
        returns (uint256 amount0, uint256 amount1) // 语句
    { // 开始块
        require(params.liquidity > 0); // require 条件
        Position storage position = _positions[params.tokenId]; // 赋值或声明

        uint128 positionLiquidity = position.liquidity; // 赋值或声明
        require(positionLiquidity >= params.liquidity); // require 条件

        PoolAddress.PoolKey memory poolKey = _poolIdToPoolKey[position.poolId]; // 赋值或声明
        IUniswapV3Pool pool = IUniswapV3Pool(PoolAddress.computeAddress(factory, poolKey)); // 赋值或声明
        (amount0, amount1) = pool.burn(position.tickLower, position.tickUpper, params.liquidity); // 赋值或声明

        require(amount0 >= params.amount0Min && amount1 >= params.amount1Min, 'Price slippage check'); // require 条件

        bytes32 positionKey = PositionKey.compute(address(this), position.tickLower, position.tickUpper); // 赋值或声明
        // this is now updated to the current transaction
        (, uint256 feeGrowthInside0LastX128, uint256 feeGrowthInside1LastX128, , ) = pool.positions(positionKey); // 赋值或声明

        position.tokensOwed0 += // 赋值或声明
            uint128(amount0) + // 语句
            uint128( // 语句
                FullMath.mulDiv( // 语句
                    feeGrowthInside0LastX128 - position.feeGrowthInside0LastX128, // 语句
                    positionLiquidity, // 语句
                    FixedPoint128.Q128 // 语句
                ) // 语句
            ); // 语句
        position.tokensOwed1 += // 赋值或声明
            uint128(amount1) + // 语句
            uint128( // 语句
                FullMath.mulDiv( // 语句
                    feeGrowthInside1LastX128 - position.feeGrowthInside1LastX128, // 语句
                    positionLiquidity, // 语句
                    FixedPoint128.Q128 // 语句
                ) // 语句
            ); // 语句

        position.feeGrowthInside0LastX128 = feeGrowthInside0LastX128; // 赋值或声明
        position.feeGrowthInside1LastX128 = feeGrowthInside1LastX128; // 赋值或声明
        // subtraction is safe because we checked positionLiquidity is gte params.liquidity
        position.liquidity = positionLiquidity - params.liquidity; // 赋值或声明

        emit DecreaseLiquidity(params.tokenId, params.liquidity, amount0, amount1); // 事件触发
    } // 结束块

    /// @inheritdoc INonfungiblePositionManager
    function collect(CollectParams calldata params) // 函数声明
        external // 语句
        payable // 语句
        override // 语句
        isAuthorizedForToken(params.tokenId) // 语句
        returns (uint256 amount0, uint256 amount1) // 语句
    { // 开始块
        require(params.amount0Max > 0 || params.amount1Max > 0); // require 条件
        // allow collecting to the nft position manager address with address 0
        address recipient = params.recipient == address(0) ? address(this) : params.recipient; // 变量声明

        Position storage position = _positions[params.tokenId]; // 赋值或声明

        PoolAddress.PoolKey memory poolKey = _poolIdToPoolKey[position.poolId]; // 赋值或声明

        IUniswapV3Pool pool = IUniswapV3Pool(PoolAddress.computeAddress(factory, poolKey)); // 赋值或声明

        (uint128 tokensOwed0, uint128 tokensOwed1) = (position.tokensOwed0, position.tokensOwed1); // 赋值或声明

        // trigger an update of the position fees owed and fee growth snapshots if it has any liquidity
        if (position.liquidity > 0) { // 开始块
            pool.burn(position.tickLower, position.tickUpper, 0); // 语句
            (, uint256 feeGrowthInside0LastX128, uint256 feeGrowthInside1LastX128, , ) = // 赋值或声明
                pool.positions(PositionKey.compute(address(this), position.tickLower, position.tickUpper)); // 语句

            tokensOwed0 += uint128( // 赋值或声明
                FullMath.mulDiv( // 语句
                    feeGrowthInside0LastX128 - position.feeGrowthInside0LastX128, // 语句
                    position.liquidity, // 语句
                    FixedPoint128.Q128 // 语句
                ) // 语句
            ); // 语句
            tokensOwed1 += uint128( // 赋值或声明
                FullMath.mulDiv( // 语句
                    feeGrowthInside1LastX128 - position.feeGrowthInside1LastX128, // 语句
                    position.liquidity, // 语句
                    FixedPoint128.Q128 // 语句
                ) // 语句
            ); // 语句

            position.feeGrowthInside0LastX128 = feeGrowthInside0LastX128; // 赋值或声明
            position.feeGrowthInside1LastX128 = feeGrowthInside1LastX128; // 赋值或声明
        } // 结束块

        // compute the arguments to give to the pool#collect method
        (uint128 amount0Collect, uint128 amount1Collect) = // 赋值或声明
            ( // 语句
                params.amount0Max > tokensOwed0 ? tokensOwed0 : params.amount0Max, // 语句
                params.amount1Max > tokensOwed1 ? tokensOwed1 : params.amount1Max // 语句
            ); // 语句

        // the actual amounts collected are returned
        (amount0, amount1) = pool.collect( // 赋值或声明
            recipient, // 语句
            position.tickLower, // 语句
            position.tickUpper, // 语句
            amount0Collect, // 语句
            amount1Collect // 语句
        ); // 语句

        // sometimes there will be a few less wei than expected due to rounding down in core, but we just subtract the full amount expected
        // instead of the actual amount so we can burn the token
        (position.tokensOwed0, position.tokensOwed1) = (tokensOwed0 - amount0Collect, tokensOwed1 - amount1Collect); // 赋值或声明

        emit Collect(params.tokenId, recipient, amount0Collect, amount1Collect); // 事件触发
    } // 结束块

    /// @inheritdoc INonfungiblePositionManager
    function burn(uint256 tokenId) external payable override isAuthorizedForToken(tokenId) { // 开始块
        Position storage position = _positions[tokenId]; // 赋值或声明
        require(position.liquidity == 0 && position.tokensOwed0 == 0 && position.tokensOwed1 == 0, 'Not cleared'); // require 条件
        delete _positions[tokenId]; // 语句
        _burn(tokenId); // 语句
    } // 结束块

    function _getAndIncrementNonce(uint256 tokenId) internal override returns (uint256) { // 开始块
        return uint256(_positions[tokenId].nonce++); // 返回语句
    } // 结束块

    /// @inheritdoc IERC721
    function getApproved(uint256 tokenId) public view override(ERC721, IERC721) returns (address) { // 开始块
        require(_exists(tokenId), 'ERC721: approved query for nonexistent token'); // require 条件

        return _positions[tokenId].operator; // 返回语句
    } // 结束块

    /// @dev Overrides _approve to use the operator in the position, which is packed with the position permit nonce
    function _approve(address to, uint256 tokenId) internal override(ERC721) { // 开始块
        _positions[tokenId].operator = to; // 赋值或声明
        emit Approval(ownerOf(tokenId), to, tokenId); // 事件触发
    } // 结束块
} // 结束块

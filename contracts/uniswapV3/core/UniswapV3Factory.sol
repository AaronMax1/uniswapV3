// SPDX-License-Identifier: BUSL-1.1
pragma solidity =0.7.6; // 编译器版本声明

import './interfaces/IUniswapV3Factory.sol'; // 导入依赖

import './UniswapV3PoolDeployer.sol'; // 导入依赖
import './NoDelegateCall.sol'; // 导入依赖

import './UniswapV3Pool.sol'; // 导入依赖

/// @title Canonical Uniswap V3 factory
/// @notice Deploys Uniswap V3 pools and manages ownership and control over pool protocol fees
contract UniswapV3Factory is IUniswapV3Factory, UniswapV3PoolDeployer, NoDelegateCall { // 开始块
    /// @inheritdoc IUniswapV3Factory
    address public override owner; // 变量声明

    /// @inheritdoc IUniswapV3Factory
    mapping(uint24 => int24) public override feeAmountTickSpacing; // 变量声明
    /// @inheritdoc IUniswapV3Factory
    mapping(address => mapping(address => mapping(uint24 => address))) public override getPool; // 变量声明

    constructor() { // 开始块
        owner = msg.sender; // 赋值或声明
        emit OwnerChanged(address(0), msg.sender); // 事件触发

        feeAmountTickSpacing[500] = 10; // 赋值或声明
        emit FeeAmountEnabled(500, 10); // 事件触发
        feeAmountTickSpacing[3000] = 60; // 赋值或声明
        emit FeeAmountEnabled(3000, 60); // 事件触发
        feeAmountTickSpacing[10000] = 200; // 赋值或声明
        emit FeeAmountEnabled(10000, 200); // 事件触发
    } // 结束块

    /// @inheritdoc IUniswapV3Factory
    function createPool( // 函数声明
        address tokenA, // 变量声明
        address tokenB, // 变量声明
        uint24 fee // 语句
    ) external override noDelegateCall returns (address pool) { // 开始块
        require(tokenA != tokenB); // require 条件
        (address token0, address token1) = tokenA < tokenB ? (tokenA, tokenB) : (tokenB, tokenA); // 赋值或声明
        require(token0 != address(0)); // require 条件
        int24 tickSpacing = feeAmountTickSpacing[fee]; // 赋值或声明
        require(tickSpacing != 0); // require 条件
        require(getPool[token0][token1][fee] == address(0)); // require 条件
        pool = deploy(address(this), token0, token1, fee, tickSpacing); // 赋值或声明
        getPool[token0][token1][fee] = pool; // 赋值或声明
        // populate mapping in the reverse direction, deliberate choice to avoid the cost of comparing addresses
        getPool[token1][token0][fee] = pool; // 赋值或声明
        emit PoolCreated(token0, token1, fee, tickSpacing, pool); // 事件触发
    } // 结束块

    /// @inheritdoc IUniswapV3Factory
    function setOwner(address _owner) external override { // 开始块
        require(msg.sender == owner); // require 条件
        emit OwnerChanged(owner, _owner); // 事件触发
        owner = _owner; // 赋值或声明
    } // 结束块

    /// @inheritdoc IUniswapV3Factory
    function enableFeeAmount(uint24 fee, int24 tickSpacing) public override { // 开始块
        require(msg.sender == owner); // require 条件
        require(fee < 1000000); // require 条件
        // tick spacing is capped at 16384 to prevent the situation where tickSpacing is so large that
        // TickBitmap#nextInitializedTickWithinOneWord overflows int24 container from a valid tick
        // 16384 ticks represents a >5x price change with ticks of 1 bips
        require(tickSpacing > 0 && tickSpacing < 16384); // require 条件
        require(feeAmountTickSpacing[fee] == 0); // require 条件

        feeAmountTickSpacing[fee] = tickSpacing; // 赋值或声明
        emit FeeAmountEnabled(fee, tickSpacing); // 事件触发
    } // 结束块
} // 结束块

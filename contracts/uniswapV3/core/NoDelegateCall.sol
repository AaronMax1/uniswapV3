// SPDX-License-Identifier: BUSL-1.1
pragma solidity =0.7.6; // 编译器版本声明

/// @title Prevents delegatecall to a contract
/// @notice Base contract that provides a modifier for preventing delegatecall to methods in a child contract
abstract contract NoDelegateCall { // 开始块
    /// @dev The original address of this contract
    address private immutable original; // 变量声明

    constructor() { // 开始块
        // Immutables are computed in the init code of the contract, and then inlined into the deployed bytecode.
        // In other words, this variable won't change when it's checked at runtime.
        original = address(this); // 赋值或声明
    } // 结束块

    /// @dev Private method is used instead of inlining into modifier because modifiers are copied into each method,
    ///     and the use of immutable means the address bytes are copied in every place the modifier is used.
    function checkNotDelegateCall() private view { // 开始块
        require(address(this) == original); // require 条件
    } // 结束块

    /// @notice Prevents delegatecall into the modified method
    modifier noDelegateCall() { // 开始块
        checkNotDelegateCall(); // 语句
        _; // 语句
    } // 结束块
} // 结束块

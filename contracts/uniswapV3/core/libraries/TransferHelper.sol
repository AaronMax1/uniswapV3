// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.6.0 <0.8.0; // 编译器版本声明

import '../interfaces/IERC20Minimal.sol'; // 导入依赖

/// @title TransferHelper
/// @notice Contains helper methods for interacting with ERC20 tokens that do not consistently return true/false
library TransferHelper { // 开始块
    /// @notice Transfers tokens from msg.sender to a recipient
    /// @dev Calls transfer on token contract, errors with TF if transfer fails
    /// @param token The contract address of the token which will be transferred
    /// @param to The recipient of the transfer
    /// @param value The value of the transfer
    function safeTransfer( // 函数声明
        address token, // 变量声明
        address to, // 变量声明
        uint256 value // 语句
    ) internal { // 开始块
        (bool success, bytes memory data) = // 赋值或声明
            token.call(abi.encodeWithSelector(IERC20Minimal.transfer.selector, to, value)); // 语句
        require(success && (data.length == 0 || abi.decode(data, (bool))), 'TF'); // require 条件
    } // 结束块
} // 结束块

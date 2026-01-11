// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.6.0 <0.8.0; // 编译器版本声明

import '@openzeppelin-3/contracts/token/ERC20/IERC20.sol'; // 导入依赖

library TransferHelper { // 开始块
    /// @notice Transfers tokens from the targeted address to the given destination
    /// @notice Errors with 'STF' if transfer fails
    /// @param token The contract address of the token to be transferred
    /// @param from The originating address from which the tokens will be transferred
    /// @param to The destination address of the transfer
    /// @param value The amount to be transferred
    function safeTransferFrom( // 函数声明
        address token, // 变量声明
        address from, // 变量声明
        address to, // 变量声明
        uint256 value // 语句
    ) internal { // 开始块
        (bool success, bytes memory data) = // 赋值或声明
            token.call(abi.encodeWithSelector(IERC20.transferFrom.selector, from, to, value)); // 语句
        require(success && (data.length == 0 || abi.decode(data, (bool))), 'STF'); // require 条件
    } // 结束块

    /// @notice Transfers tokens from msg.sender to a recipient
    /// @dev Errors with ST if transfer fails
    /// @param token The contract address of the token which will be transferred
    /// @param to The recipient of the transfer
    /// @param value The value of the transfer
    function safeTransfer( // 函数声明
        address token, // 变量声明
        address to, // 变量声明
        uint256 value // 语句
    ) internal { // 开始块
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(IERC20.transfer.selector, to, value)); // 赋值或声明
        require(success && (data.length == 0 || abi.decode(data, (bool))), 'ST'); // require 条件
    } // 结束块

    /// @notice Approves the stipulated contract to spend the given allowance in the given token
    /// @dev Errors with 'SA' if transfer fails
    /// @param token The contract address of the token to be approved
    /// @param to The target of the approval
    /// @param value The amount of the given token the target will be allowed to spend
    function safeApprove( // 函数声明
        address token, // 变量声明
        address to, // 变量声明
        uint256 value // 语句
    ) internal { // 开始块
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(IERC20.approve.selector, to, value)); // 赋值或声明
        require(success && (data.length == 0 || abi.decode(data, (bool))), 'SA'); // require 条件
    } // 结束块

    /// @notice Transfers ETH to the recipient address
    /// @dev Fails with `STE`
    /// @param to The destination of the transfer
    /// @param value The value to be transferred
    function safeTransferETH(address to, uint256 value) internal { // 开始块
        (bool success, ) = to.call{value: value}(new bytes(0)); // 赋值或声明
        require(success, 'STE'); // require 条件
    } // 结束块
} // 结束块

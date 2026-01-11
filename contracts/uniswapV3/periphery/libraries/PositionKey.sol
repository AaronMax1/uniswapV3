// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.5.0 <0.8.0; // 编译器版本声明

library PositionKey { // 开始块
    /// @dev Returns the key of the position in the core library
    function compute( // 函数声明
        address owner, // 变量声明
        int24 tickLower, // 语句
        int24 tickUpper // 语句
    ) internal pure returns (bytes32) { // 开始块
        return keccak256(abi.encodePacked(owner, tickLower, tickUpper)); // 返回语句
    } // 结束块
} // 结束块

// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.7.0 <0.8.0; // 编译器版本声明

/// @title Function for getting the current chain ID
library ChainId { // 开始块
    /// @dev Gets the current chain ID
    /// @return chainId The current chain ID
    function get() internal pure returns (uint256 chainId) { // 开始块
        assembly { // 开始块
            chainId := chainid() // 赋值或声明
        } // 结束块
    } // 结束块
} // 结束块

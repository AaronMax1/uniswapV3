// SPDX-License-Identifier: MIT
pragma solidity =0.7.6; // 编译器版本声明
pragma abicoder v2; // 编译器版本声明

/// @notice A fork of Multicall2 specifically tailored for the Uniswap Interface
contract UniswapInterfaceMulticall { // 开始块
    struct Call { // 开始块
        address target; // 变量声明
        uint256 gasLimit; // 语句
        bytes callData; // 变量声明
    } // 结束块

    struct Result { // 开始块
        bool success; // 变量声明
        uint256 gasUsed; // 语句
        bytes returnData; // 变量声明
    } // 结束块

    function getCurrentBlockTimestamp() public view returns (uint256 timestamp) { // 开始块
        timestamp = block.timestamp; // 赋值或声明
    } // 结束块

    function getEthBalance(address addr) public view returns (uint256 balance) { // 开始块
        balance = addr.balance; // 赋值或声明
    } // 结束块

    function multicall(Call[] memory calls) public returns (uint256 blockNumber, Result[] memory returnData) { // 开始块
        blockNumber = block.number; // 赋值或声明
        returnData = new Result[](calls.length); // 赋值或声明
        for (uint256 i = 0; i < calls.length; i++) { // 开始块
            (address target, uint256 gasLimit, bytes memory callData) = // 赋值或声明
                (calls[i].target, calls[i].gasLimit, calls[i].callData); // 语句
            uint256 gasLeftBefore = gasleft(); // 赋值或声明
            (bool success, bytes memory ret) = target.call{gas: gasLimit}(callData); // 赋值或声明
            uint256 gasUsed = gasLeftBefore - gasleft(); // 赋值或声明
            returnData[i] = Result(success, gasUsed, ret); // 赋值或声明
        } // 结束块
    } // 结束块
} // 结束块

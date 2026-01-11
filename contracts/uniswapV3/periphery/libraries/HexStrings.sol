// SPDX-License-Identifier: MIT
pragma solidity =0.7.6; // 编译器版本声明

library HexStrings { // 开始块
    bytes16 internal constant ALPHABET = '0123456789abcdef'; // 赋值或声明

    /// @notice Converts a `uint256` to its ASCII `string` hexadecimal representation with fixed length.
    /// @dev Credit to Open Zeppelin under MIT license https://github.com/OpenZeppelin/openzeppelin-contracts/blob/243adff49ce1700e0ecb99fe522fb16cff1d1ddc/contracts/utils/Strings.sol#L55
    function toHexString(uint256 value, uint256 length) internal pure returns (string memory) { // 开始块
        bytes memory buffer = new bytes(2 * length + 2); // 变量声明
        buffer[0] = '0'; // 赋值或声明
        buffer[1] = 'x'; // 赋值或声明
        for (uint256 i = 2 * length + 1; i > 1; --i) { // 开始块
            buffer[i] = ALPHABET[value & 0xf]; // 赋值或声明
            value >>= 4; // 赋值或声明
        } // 结束块
        require(value == 0, 'Strings: hex length insufficient'); // require 条件
        return string(buffer); // 返回语句
    } // 结束块

    function toHexStringNoPrefix(uint256 value, uint256 length) internal pure returns (string memory) { // 开始块
        bytes memory buffer = new bytes(2 * length); // 变量声明
        for (uint256 i = buffer.length; i > 0; i--) { // 开始块
            buffer[i - 1] = ALPHABET[value & 0xf]; // 赋值或声明
            value >>= 4; // 赋值或声明
        } // 结束块
        return string(buffer); // 返回语句
    } // 结束块
} // 结束块

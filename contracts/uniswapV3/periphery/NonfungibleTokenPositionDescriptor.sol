// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity =0.7.6; // 编译器版本声明
pragma abicoder v2; // 编译器版本声明

import '../core/interfaces/IUniswapV3Pool.sol'; // 导入依赖
import '../lib/libraries/SafeERC20Namer.sol'; // 导入依赖

import './libraries/ChainId.sol'; // 导入依赖
import './interfaces/INonfungiblePositionManager.sol'; // 导入依赖
import './interfaces/INonfungibleTokenPositionDescriptor.sol'; // 导入依赖
import './interfaces/IERC20Metadata.sol'; // 导入依赖
import './libraries/PoolAddress.sol'; // 导入依赖
import './libraries/NFTDescriptor.sol'; // 导入依赖
import './libraries/TokenRatioSortOrder.sol'; // 导入依赖

/// @title Describes NFT token positions
/// @notice Produces a string containing the data URI for a JSON metadata string
contract NonfungibleTokenPositionDescriptor is INonfungibleTokenPositionDescriptor { // 开始块
    address private constant DAI = 0x6B175474E89094C44Da98b954EedeAC495271d0F; // 变量声明
    address private constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48; // 变量声明
    address private constant USDT = 0xdAC17F958D2ee523a2206206994597C13D831ec7; // 变量声明
    address private constant TBTC = 0x8dAEBADE922dF735c38C80C7eBD708Af50815fAa; // 变量声明
    address private constant WBTC = 0x2260FAC5E5542a773Aa44fBCfeDf7C193bc2C599; // 变量声明

    address public immutable WETH9; // 变量声明
    /// @dev A null-terminated string
    bytes32 public immutable nativeCurrencyLabelBytes; // 语句

    constructor(address _WETH9, bytes32 _nativeCurrencyLabelBytes) { // 开始块
        WETH9 = _WETH9; // 赋值或声明
        nativeCurrencyLabelBytes = _nativeCurrencyLabelBytes; // 赋值或声明
    } // 结束块

    /// @notice Returns the native currency label as a string
    function nativeCurrencyLabel() public view returns (string memory) { // 开始块
        uint256 len = 0; // 赋值或声明
        while (len < 32 && nativeCurrencyLabelBytes[len] != 0) { // 开始块
            len++; // 语句
        } // 结束块
        bytes memory b = new bytes(len); // 变量声明
        for (uint256 i = 0; i < len; i++) { // 开始块
            b[i] = nativeCurrencyLabelBytes[i]; // 赋值或声明
        } // 结束块
        return string(b); // 返回语句
    } // 结束块

    /// @inheritdoc INonfungibleTokenPositionDescriptor
    function tokenURI(INonfungiblePositionManager positionManager, uint256 tokenId) // 函数声明
        external // 语句
        view // 语句
        override // 语句
        returns (string memory) // 语句
    { // 开始块
        (, , address token0, address token1, uint24 fee, int24 tickLower, int24 tickUpper, , , , , ) = // 赋值或声明
            positionManager.positions(tokenId); // 语句

        IUniswapV3Pool pool = // 赋值或声明
            IUniswapV3Pool( // 语句
                PoolAddress.computeAddress( // 语句
                    positionManager.factory(), // 语句
                    PoolAddress.PoolKey({token0: token0, token1: token1, fee: fee}) // 语句
                ) // 语句
            ); // 语句

        bool _flipRatio = flipRatio(token0, token1, ChainId.get()); // 变量声明
        address quoteTokenAddress = !_flipRatio ? token1 : token0; // 变量声明
        address baseTokenAddress = !_flipRatio ? token0 : token1; // 变量声明
        (, int24 tick, , , , , ) = pool.slot0(); // 赋值或声明

        return // 返回语句
            NFTDescriptor.constructTokenURI( // 语句
                NFTDescriptor.ConstructTokenURIParams({ // 开始块
                    tokenId: tokenId, // 语句
                    quoteTokenAddress: quoteTokenAddress, // 语句
                    baseTokenAddress: baseTokenAddress, // 语句
                    quoteTokenSymbol: quoteTokenAddress == WETH9 // 赋值或声明
                        ? nativeCurrencyLabel() // 语句
                        : SafeERC20Namer.tokenSymbol(quoteTokenAddress), // 语句
                    baseTokenSymbol: baseTokenAddress == WETH9 // 赋值或声明
                        ? nativeCurrencyLabel() // 语句
                        : SafeERC20Namer.tokenSymbol(baseTokenAddress), // 语句
                    quoteTokenDecimals: IERC20Metadata(quoteTokenAddress).decimals(), // 语句
                    baseTokenDecimals: IERC20Metadata(baseTokenAddress).decimals(), // 语句
                    flipRatio: _flipRatio, // 语句
                    tickLower: tickLower, // 语句
                    tickUpper: tickUpper, // 语句
                    tickCurrent: tick, // 语句
                    tickSpacing: pool.tickSpacing(), // 语句
                    fee: fee, // 语句
                    poolAddress: address(pool) // 语句
                }) // 结束块
            ); // 语句
    } // 结束块

    function flipRatio( // 函数声明
        address token0, // 变量声明
        address token1, // 变量声明
        uint256 chainId // 语句
    ) public view returns (bool) { // 开始块
        return tokenRatioPriority(token0, chainId) > tokenRatioPriority(token1, chainId); // 返回语句
    } // 结束块

    function tokenRatioPriority(address token, uint256 chainId) public view returns (int256) { // 开始块
        if (token == WETH9) { // 开始块
            return TokenRatioSortOrder.DENOMINATOR; // 返回语句
        } // 结束块
        if (chainId == 1) { // 开始块
            if (token == USDC) { // 开始块
                return TokenRatioSortOrder.NUMERATOR_MOST; // 返回语句
            } else if (token == USDT) { // 结束块
                return TokenRatioSortOrder.NUMERATOR_MORE; // 返回语句
            } else if (token == DAI) { // 结束块
                return TokenRatioSortOrder.NUMERATOR; // 返回语句
            } else if (token == TBTC) { // 结束块
                return TokenRatioSortOrder.DENOMINATOR_MORE; // 返回语句
            } else if (token == WBTC) { // 结束块
                return TokenRatioSortOrder.DENOMINATOR_MOST; // 返回语句
            } else { // 结束块
                return 0; // 返回语句
            } // 结束块
        } // 结束块
        return 0; // 返回语句
    } // 结束块
} // 结束块

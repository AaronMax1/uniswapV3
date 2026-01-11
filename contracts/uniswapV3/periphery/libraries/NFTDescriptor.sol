// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.7.0 <0.8.0; // 编译器版本声明
pragma abicoder v2; // 编译器版本声明

import '../../core/interfaces/IUniswapV3Pool.sol'; // 导入依赖
import '../../core/libraries/TickMath.sol'; // 导入依赖
import '../../core/libraries/BitMath.sol'; // 导入依赖
import '../../core/libraries/FullMath.sol'; // 导入依赖
import '@openzeppelin-3/contracts/utils/Strings.sol'; // 导入依赖
import '@openzeppelin-3/contracts/math/SafeMath.sol'; // 导入依赖
import '@openzeppelin-3/contracts/math/SignedSafeMath.sol'; // 导入依赖
import 'base64-sol/base64.sol'; // 导入依赖
import './HexStrings.sol'; // 导入依赖
import './NFTSVG.sol'; // 导入依赖

library NFTDescriptor { // 开始块
    using TickMath for int24; // using 指令
    using Strings for uint256; // using 指令
    using SafeMath for uint256; // using 指令
    using SafeMath for uint160; // using 指令
    using SafeMath for uint8; // using 指令
    using SignedSafeMath for int256; // using 指令
    using HexStrings for uint256; // using 指令

    uint256 constant sqrt10X128 = 1076067327063303206878105757264492625226; // 赋值或声明

    struct ConstructTokenURIParams { // 开始块
        uint256 tokenId; // 语句
        address quoteTokenAddress; // 变量声明
        address baseTokenAddress; // 变量声明
        string quoteTokenSymbol; // 变量声明
        string baseTokenSymbol; // 变量声明
        uint8 quoteTokenDecimals; // 语句
        uint8 baseTokenDecimals; // 语句
        bool flipRatio; // 变量声明
        int24 tickLower; // 语句
        int24 tickUpper; // 语句
        int24 tickCurrent; // 语句
        int24 tickSpacing; // 语句
        uint24 fee; // 语句
        address poolAddress; // 变量声明
    } // 结束块

    function constructTokenURI(ConstructTokenURIParams memory params) public pure returns (string memory) { // 开始块
        string memory name = generateName(params, feeToPercentString(params.fee)); // 变量声明
        string memory descriptionPartOne = // 变量声明
            generateDescriptionPartOne( // 语句
                escapeQuotes(params.quoteTokenSymbol), // 语句
                escapeQuotes(params.baseTokenSymbol), // 语句
                addressToString(params.poolAddress) // 语句
            ); // 语句
        string memory descriptionPartTwo = // 变量声明
            generateDescriptionPartTwo( // 语句
                params.tokenId.toString(), // 语句
                escapeQuotes(params.baseTokenSymbol), // 语句
                addressToString(params.quoteTokenAddress), // 语句
                addressToString(params.baseTokenAddress), // 语句
                feeToPercentString(params.fee) // 语句
            ); // 语句
        string memory image = Base64.encode(bytes(generateSVGImage(params))); // 变量声明

        return // 返回语句
            string( // 变量声明
                abi.encodePacked( // 语句
                    'data:application/json;base64,', // 语句
                    Base64.encode( // 语句
                        bytes( // 变量声明
                            abi.encodePacked( // 语句
                                '{"name":"', // 语句
                                name, // 语句
                                '", "description":"', // 语句
                                descriptionPartOne, // 语句
                                descriptionPartTwo, // 语句
                                '", "image": "', // 语句
                                'data:image/svg+xml;base64,', // 语句
                                image, // 语句
                                '"}' // 语句
                            ) // 语句
                        ) // 语句
                    ) // 语句
                ) // 语句
            ); // 语句
    } // 结束块

    function escapeQuotes(string memory symbol) internal pure returns (string memory) { // 开始块
        bytes memory symbolBytes = bytes(symbol); // 变量声明
        uint8 quotesCount = 0; // 赋值或声明
        for (uint8 i = 0; i < symbolBytes.length; i++) { // 开始块
            if (symbolBytes[i] == '"') { // 开始块
                quotesCount++; // 语句
            } // 结束块
        } // 结束块
        if (quotesCount > 0) { // 开始块
            bytes memory escapedBytes = new bytes(symbolBytes.length + (quotesCount)); // 变量声明
            uint256 index; // 语句
            for (uint8 i = 0; i < symbolBytes.length; i++) { // 开始块
                if (symbolBytes[i] == '"') { // 开始块
                    escapedBytes[index++] = '\\'; // 赋值或声明
                } // 结束块
                escapedBytes[index++] = symbolBytes[i]; // 赋值或声明
            } // 结束块
            return string(escapedBytes); // 返回语句
        } // 结束块
        return symbol; // 返回语句
    } // 结束块

    function generateDescriptionPartOne( // 函数声明
        string memory quoteTokenSymbol, // 变量声明
        string memory baseTokenSymbol, // 变量声明
        string memory poolAddress // 变量声明
    ) private pure returns (string memory) { // 开始块
        return // 返回语句
            string( // 变量声明
                abi.encodePacked( // 语句
                    'This NFT represents a liquidity position in a Uniswap V3 ', // 语句
                    quoteTokenSymbol, // 语句
                    '-', // 语句
                    baseTokenSymbol, // 语句
                    ' pool. ', // 语句
                    'The owner of this NFT can modify or redeem the position.\\n', // 语句
                    '\\nPool Address: ', // 语句
                    poolAddress, // 语句
                    '\\n', // 语句
                    quoteTokenSymbol // 语句
                ) // 语句
            ); // 语句
    } // 结束块

    function generateDescriptionPartTwo( // 函数声明
        string memory tokenId, // 变量声明
        string memory baseTokenSymbol, // 变量声明
        string memory quoteTokenAddress, // 变量声明
        string memory baseTokenAddress, // 变量声明
        string memory feeTier // 变量声明
    ) private pure returns (string memory) { // 开始块
        return // 返回语句
            string( // 变量声明
                abi.encodePacked( // 语句
                    ' Address: ', // 语句
                    quoteTokenAddress, // 语句
                    '\\n', // 语句
                    baseTokenSymbol, // 语句
                    ' Address: ', // 语句
                    baseTokenAddress, // 语句
                    '\\nFee Tier: ', // 语句
                    feeTier, // 语句
                    '\\nToken ID: ', // 语句
                    tokenId, // 语句
                    '\\n\\n', // 语句
                    unicode'⚠️ DISCLAIMER: Due diligence is imperative when assessing this NFT. Make sure token addresses match the expected tokens, as token symbols may be imitated.' // 语句
                ) // 语句
            ); // 语句
    } // 结束块

    function generateName(ConstructTokenURIParams memory params, string memory feeTier) // 函数声明
        private // 语句
        pure // 语句
        returns (string memory) // 语句
    { // 开始块
        return // 返回语句
            string( // 变量声明
                abi.encodePacked( // 语句
                    'Uniswap - ', // 语句
                    feeTier, // 语句
                    ' - ', // 语句
                    escapeQuotes(params.quoteTokenSymbol), // 语句
                    '/', // 语句
                    escapeQuotes(params.baseTokenSymbol), // 语句
                    ' - ', // 语句
                    tickToDecimalString( // 语句
                        !params.flipRatio ? params.tickLower : params.tickUpper, // 语句
                        params.tickSpacing, // 语句
                        params.baseTokenDecimals, // 语句
                        params.quoteTokenDecimals, // 语句
                        params.flipRatio // 语句
                    ), // 语句
                    '<>', // 语句
                    tickToDecimalString( // 语句
                        !params.flipRatio ? params.tickUpper : params.tickLower, // 语句
                        params.tickSpacing, // 语句
                        params.baseTokenDecimals, // 语句
                        params.quoteTokenDecimals, // 语句
                        params.flipRatio // 语句
                    ) // 语句
                ) // 语句
            ); // 语句
    } // 结束块

    struct DecimalStringParams { // 开始块
        // significant figures of decimal
        uint256 sigfigs; // 语句
        // length of decimal string
        uint8 bufferLength; // 语句
        // ending index for significant figures (funtion works backwards when copying sigfigs)
        uint8 sigfigIndex; // 语句
        // index of decimal place (0 if no decimal)
        uint8 decimalIndex; // 语句
        // start index for trailing/leading 0's for very small/large numbers
        uint8 zerosStartIndex; // 语句
        // end index for trailing/leading 0's for very small/large numbers
        uint8 zerosEndIndex; // 语句
        // true if decimal number is less than one
        bool isLessThanOne; // 变量声明
        // true if string should include "%"
        bool isPercent; // 变量声明
    } // 结束块

    function generateDecimalString(DecimalStringParams memory params) private pure returns (string memory) { // 开始块
        bytes memory buffer = new bytes(params.bufferLength); // 变量声明
        if (params.isPercent) { // 开始块
            buffer[buffer.length - 1] = '%'; // 赋值或声明
        } // 结束块
        if (params.isLessThanOne) { // 开始块
            buffer[0] = '0'; // 赋值或声明
            buffer[1] = '.'; // 赋值或声明
        } // 结束块

        // add leading/trailing 0's
        for (uint256 zerosCursor = params.zerosStartIndex; zerosCursor < params.zerosEndIndex.add(1); zerosCursor++) { // 开始块
            buffer[zerosCursor] = bytes1(uint8(48)); // 赋值或声明
        } // 结束块
        // add sigfigs
        while (params.sigfigs > 0) { // 开始块
            if (params.decimalIndex > 0 && params.sigfigIndex == params.decimalIndex) { // 开始块
                buffer[params.sigfigIndex--] = '.'; // 赋值或声明
            } // 结束块
            buffer[params.sigfigIndex--] = bytes1(uint8(uint256(48).add(params.sigfigs % 10))); // 赋值或声明
            params.sigfigs /= 10; // 赋值或声明
        } // 结束块
        return string(buffer); // 返回语句
    } // 结束块

    function tickToDecimalString( // 函数声明
        int24 tick, // 语句
        int24 tickSpacing, // 语句
        uint8 baseTokenDecimals, // 语句
        uint8 quoteTokenDecimals, // 语句
        bool flipRatio // 变量声明
    ) internal pure returns (string memory) { // 开始块
        if (tick == (TickMath.MIN_TICK / tickSpacing) * tickSpacing) { // 开始块
            return !flipRatio ? 'MIN' : 'MAX'; // 返回语句
        } else if (tick == (TickMath.MAX_TICK / tickSpacing) * tickSpacing) { // 结束块
            return !flipRatio ? 'MAX' : 'MIN'; // 返回语句
        } else { // 结束块
            uint160 sqrtRatioX96 = TickMath.getSqrtRatioAtTick(tick); // 赋值或声明
            if (flipRatio) { // 开始块
                sqrtRatioX96 = uint160(uint256(1 << 192).div(sqrtRatioX96)); // 赋值或声明
            } // 结束块
            return fixedPointToDecimalString(sqrtRatioX96, baseTokenDecimals, quoteTokenDecimals); // 返回语句
        } // 结束块
    } // 结束块

    function sigfigsRounded(uint256 value, uint8 digits) private pure returns (uint256, bool) { // 开始块
        bool extraDigit; // 变量声明
        if (digits > 5) { // 开始块
            value = value.div((10**(digits - 5))); // 赋值或声明
        } // 结束块
        bool roundUp = value % 10 > 4; // 变量声明
        value = value.div(10); // 赋值或声明
        if (roundUp) { // 开始块
            value = value + 1; // 赋值或声明
        } // 结束块
        // 99999 -> 100000 gives an extra sigfig
        if (value == 100000) { // 开始块
            value /= 10; // 赋值或声明
            extraDigit = true; // 赋值或声明
        } // 结束块
        return (value, extraDigit); // 返回语句
    } // 结束块

    function adjustForDecimalPrecision( // 函数声明
        uint160 sqrtRatioX96, // 语句
        uint8 baseTokenDecimals, // 语句
        uint8 quoteTokenDecimals // 语句
    ) private pure returns (uint256 adjustedSqrtRatioX96) { // 开始块
        uint256 difference = abs(int256(baseTokenDecimals).sub(int256(quoteTokenDecimals))); // 赋值或声明
        if (difference > 0 && difference <= 18) { // 开始块
            if (baseTokenDecimals > quoteTokenDecimals) { // 开始块
                adjustedSqrtRatioX96 = sqrtRatioX96.mul(10**(difference.div(2))); // 赋值或声明
                if (difference % 2 == 1) { // 开始块
                    adjustedSqrtRatioX96 = FullMath.mulDiv(adjustedSqrtRatioX96, sqrt10X128, 1 << 128); // 赋值或声明
                } // 结束块
            } else { // 结束块
                adjustedSqrtRatioX96 = sqrtRatioX96.div(10**(difference.div(2))); // 赋值或声明
                if (difference % 2 == 1) { // 开始块
                    adjustedSqrtRatioX96 = FullMath.mulDiv(adjustedSqrtRatioX96, 1 << 128, sqrt10X128); // 赋值或声明
                } // 结束块
            } // 结束块
        } else { // 结束块
            adjustedSqrtRatioX96 = uint256(sqrtRatioX96); // 赋值或声明
        } // 结束块
    } // 结束块

    function abs(int256 x) private pure returns (uint256) { // 开始块
        return uint256(x >= 0 ? x : -x); // 返回语句
    } // 结束块

    // @notice Returns string that includes first 5 significant figures of a decimal number
    // @param sqrtRatioX96 a sqrt price
    function fixedPointToDecimalString( // 函数声明
        uint160 sqrtRatioX96, // 语句
        uint8 baseTokenDecimals, // 语句
        uint8 quoteTokenDecimals // 语句
    ) internal pure returns (string memory) { // 开始块
        uint256 adjustedSqrtRatioX96 = adjustForDecimalPrecision(sqrtRatioX96, baseTokenDecimals, quoteTokenDecimals); // 赋值或声明
        uint256 value = FullMath.mulDiv(adjustedSqrtRatioX96, adjustedSqrtRatioX96, 1 << 64); // 赋值或声明

        bool priceBelow1 = adjustedSqrtRatioX96 < 2**96; // 变量声明
        if (priceBelow1) { // 开始块
            // 10 ** 43 is precision needed to retreive 5 sigfigs of smallest possible price + 1 for rounding
            value = FullMath.mulDiv(value, 10**44, 1 << 128); // 赋值或声明
        } else { // 结束块
            // leave precision for 4 decimal places + 1 place for rounding
            value = FullMath.mulDiv(value, 10**5, 1 << 128); // 赋值或声明
        } // 结束块

        // get digit count
        uint256 temp = value; // 赋值或声明
        uint8 digits; // 语句
        while (temp != 0) { // 开始块
            digits++; // 语句
            temp /= 10; // 赋值或声明
        } // 结束块
        // don't count extra digit kept for rounding
        digits = digits - 1; // 赋值或声明

        // address rounding
        (uint256 sigfigs, bool extraDigit) = sigfigsRounded(value, digits); // 赋值或声明
        if (extraDigit) { // 开始块
            digits++; // 语句
        } // 结束块

        DecimalStringParams memory params; // 语句
        if (priceBelow1) { // 开始块
            // 7 bytes ( "0." and 5 sigfigs) + leading 0's bytes
            params.bufferLength = uint8(uint8(7).add(uint8(43).sub(digits))); // 赋值或声明
            params.zerosStartIndex = 2; // 赋值或声明
            params.zerosEndIndex = uint8(uint256(43).sub(digits).add(1)); // 赋值或声明
            params.sigfigIndex = uint8(params.bufferLength.sub(1)); // 赋值或声明
        } else if (digits >= 9) { // 结束块
            // no decimal in price string
            params.bufferLength = uint8(digits.sub(4)); // 赋值或声明
            params.zerosStartIndex = 5; // 赋值或声明
            params.zerosEndIndex = uint8(params.bufferLength.sub(1)); // 赋值或声明
            params.sigfigIndex = 4; // 赋值或声明
        } else { // 结束块
            // 5 sigfigs surround decimal
            params.bufferLength = 6; // 赋值或声明
            params.sigfigIndex = 5; // 赋值或声明
            params.decimalIndex = uint8(digits.sub(5).add(1)); // 赋值或声明
        } // 结束块
        params.sigfigs = sigfigs; // 赋值或声明
        params.isLessThanOne = priceBelow1; // 赋值或声明
        params.isPercent = false; // 赋值或声明

        return generateDecimalString(params); // 返回语句
    } // 结束块

    // @notice Returns string as decimal percentage of fee amount.
    // @param fee fee amount
    function feeToPercentString(uint24 fee) internal pure returns (string memory) { // 开始块
        if (fee == 0) { // 开始块
            return '0%'; // 返回语句
        } // 结束块
        uint24 temp = fee; // 赋值或声明
        uint256 digits; // 语句
        uint8 numSigfigs; // 语句
        while (temp != 0) { // 开始块
            if (numSigfigs > 0) { // 开始块
                // count all digits preceding least significant figure
                numSigfigs++; // 语句
            } else if (temp % 10 != 0) { // 结束块
                numSigfigs++; // 语句
            } // 结束块
            digits++; // 语句
            temp /= 10; // 赋值或声明
        } // 结束块

        DecimalStringParams memory params; // 语句
        uint256 nZeros; // 语句
        if (digits >= 5) { // 开始块
            // if decimal > 1 (5th digit is the ones place)
            uint256 decimalPlace = digits.sub(numSigfigs) >= 4 ? 0 : 1; // 赋值或声明
            nZeros = digits.sub(5) < (numSigfigs.sub(1)) ? 0 : digits.sub(5).sub(numSigfigs.sub(1)); // 赋值或声明
            params.zerosStartIndex = numSigfigs; // 赋值或声明
            params.zerosEndIndex = uint8(params.zerosStartIndex.add(nZeros).sub(1)); // 赋值或声明
            params.sigfigIndex = uint8(params.zerosStartIndex.sub(1).add(decimalPlace)); // 赋值或声明
            params.bufferLength = uint8(nZeros.add(numSigfigs.add(1)).add(decimalPlace)); // 赋值或声明
        } else { // 结束块
            // else if decimal < 1
            nZeros = uint256(5).sub(digits); // 赋值或声明
            params.zerosStartIndex = 2; // 赋值或声明
            params.zerosEndIndex = uint8(nZeros.add(params.zerosStartIndex).sub(1)); // 赋值或声明
            params.bufferLength = uint8(nZeros.add(numSigfigs.add(2))); // 赋值或声明
            params.sigfigIndex = uint8((params.bufferLength).sub(2)); // 赋值或声明
            params.isLessThanOne = true; // 赋值或声明
        } // 结束块
        params.sigfigs = uint256(fee).div(10**(digits.sub(numSigfigs))); // 赋值或声明
        params.isPercent = true; // 赋值或声明
        params.decimalIndex = digits > 4 ? uint8(digits.sub(4)) : 0; // 赋值或声明

        return generateDecimalString(params); // 返回语句
    } // 结束块

    function addressToString(address addr) internal pure returns (string memory) { // 开始块
        return (uint256(addr)).toHexString(20); // 返回语句
    } // 结束块

    function generateSVGImage(ConstructTokenURIParams memory params) internal pure returns (string memory svg) { // 开始块
        NFTSVG.SVGParams memory svgParams = // 赋值或声明
            NFTSVG.SVGParams({ // 开始块
                quoteToken: addressToString(params.quoteTokenAddress), // 语句
                baseToken: addressToString(params.baseTokenAddress), // 语句
                poolAddress: params.poolAddress, // 语句
                quoteTokenSymbol: params.quoteTokenSymbol, // 语句
                baseTokenSymbol: params.baseTokenSymbol, // 语句
                feeTier: feeToPercentString(params.fee), // 语句
                tickLower: params.tickLower, // 语句
                tickUpper: params.tickUpper, // 语句
                tickSpacing: params.tickSpacing, // 语句
                overRange: overRange(params.tickLower, params.tickUpper, params.tickCurrent), // 语句
                tokenId: params.tokenId, // 语句
                color0: tokenToColorHex(uint256(params.quoteTokenAddress), 136), // 语句
                color1: tokenToColorHex(uint256(params.baseTokenAddress), 136), // 语句
                color2: tokenToColorHex(uint256(params.quoteTokenAddress), 0), // 语句
                color3: tokenToColorHex(uint256(params.baseTokenAddress), 0), // 语句
                x1: scale(getCircleCoord(uint256(params.quoteTokenAddress), 16, params.tokenId), 0, 255, 16, 274), // 语句
                y1: scale(getCircleCoord(uint256(params.baseTokenAddress), 16, params.tokenId), 0, 255, 100, 484), // 语句
                x2: scale(getCircleCoord(uint256(params.quoteTokenAddress), 32, params.tokenId), 0, 255, 16, 274), // 语句
                y2: scale(getCircleCoord(uint256(params.baseTokenAddress), 32, params.tokenId), 0, 255, 100, 484), // 语句
                x3: scale(getCircleCoord(uint256(params.quoteTokenAddress), 48, params.tokenId), 0, 255, 16, 274), // 语句
                y3: scale(getCircleCoord(uint256(params.baseTokenAddress), 48, params.tokenId), 0, 255, 100, 484) // 语句
            }); // 结束块

        return NFTSVG.generateSVG(svgParams); // 返回语句
    } // 结束块

    function overRange( // 函数声明
        int24 tickLower, // 语句
        int24 tickUpper, // 语句
        int24 tickCurrent // 语句
    ) private pure returns (int8) { // 开始块
        if (tickCurrent < tickLower) { // 开始块
            return -1; // 返回语句
        } else if (tickCurrent > tickUpper) { // 结束块
            return 1; // 返回语句
        } else { // 结束块
            return 0; // 返回语句
        } // 结束块
    } // 结束块

    function scale( // 函数声明
        uint256 n, // 语句
        uint256 inMn, // 语句
        uint256 inMx, // 语句
        uint256 outMn, // 语句
        uint256 outMx // 语句
    ) private pure returns (string memory) { // 开始块
        return (n.sub(inMn).mul(outMx.sub(outMn)).div(inMx.sub(inMn)).add(outMn)).toString(); // 返回语句
    } // 结束块

    function tokenToColorHex(uint256 token, uint256 offset) internal pure returns (string memory str) { // 开始块
        return string((token >> offset).toHexStringNoPrefix(3)); // 返回语句
    } // 结束块

    function getCircleCoord( // 函数声明
        uint256 tokenAddress, // 语句
        uint256 offset, // 语句
        uint256 tokenId // 语句
    ) internal pure returns (uint256) { // 开始块
        return (sliceTokenHex(tokenAddress, offset) * tokenId) % 255; // 返回语句
    } // 结束块

    function sliceTokenHex(uint256 token, uint256 offset) internal pure returns (uint256) { // 开始块
        return uint256(uint8(token >> offset)); // 返回语句
    } // 结束块
} // 结束块

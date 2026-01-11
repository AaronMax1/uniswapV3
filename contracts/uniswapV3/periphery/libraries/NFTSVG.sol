// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity >=0.7.6 <0.8.0; // 编译器版本声明

import '@openzeppelin-3/contracts/utils/Strings.sol'; // 导入依赖
import '../../core/libraries/BitMath.sol'; // 导入依赖
import 'base64-sol/base64.sol'; // 导入依赖

/// @title NFTSVG
/// @notice Provides a function for generating an SVG associated with a Uniswap NFT
library NFTSVG { // 开始块
    using Strings for uint256; // using 指令

    string constant curve1 = 'M1 1C41 41 105 105 145 145'; // 变量声明
    string constant curve2 = 'M1 1C33 49 97 113 145 145'; // 变量声明
    string constant curve3 = 'M1 1C33 57 89 113 145 145'; // 变量声明
    string constant curve4 = 'M1 1C25 65 81 121 145 145'; // 变量声明
    string constant curve5 = 'M1 1C17 73 73 129 145 145'; // 变量声明
    string constant curve6 = 'M1 1C9 81 65 137 145 145'; // 变量声明
    string constant curve7 = 'M1 1C1 89 57.5 145 145 145'; // 变量声明
    string constant curve8 = 'M1 1C1 97 49 145 145 145'; // 变量声明

    struct SVGParams { // 开始块
        string quoteToken; // 变量声明
        string baseToken; // 变量声明
        address poolAddress; // 变量声明
        string quoteTokenSymbol; // 变量声明
        string baseTokenSymbol; // 变量声明
        string feeTier; // 变量声明
        int24 tickLower; // 语句
        int24 tickUpper; // 语句
        int24 tickSpacing; // 语句
        int8 overRange; // 语句
        uint256 tokenId; // 语句
        string color0; // 变量声明
        string color1; // 变量声明
        string color2; // 变量声明
        string color3; // 变量声明
        string x1; // 变量声明
        string y1; // 变量声明
        string x2; // 变量声明
        string y2; // 变量声明
        string x3; // 变量声明
        string y3; // 变量声明
    } // 结束块

    function generateSVG(SVGParams memory params) internal pure returns (string memory svg) { // 开始块
        /*
        address: "0xe8ab59d3bcde16a29912de83a90eb39628cfc163", // 变量声明
        msg: "Forged in SVG for Uniswap in 2021 by 0xe8ab59d3bcde16a29912de83a90eb39628cfc163", // 语句
        sig: "0x2df0e99d9cbfec33a705d83f75666d98b22dea7c1af412c584f7d626d83f02875993df740dc87563b9c73378f8462426da572d7989de88079a382ad96c57b68d1b", // 语句
        version: "2" // 语句
        */
        return // 返回语句
            string( // 变量声明
                abi.encodePacked( // 语句
                    generateSVGDefs(params), // 语句
                    generateSVGBorderText( // 语句
                        params.quoteToken, // 语句
                        params.baseToken, // 语句
                        params.quoteTokenSymbol, // 语句
                        params.baseTokenSymbol // 语句
                    ), // 语句
                    generateSVGCardMantle(params.quoteTokenSymbol, params.baseTokenSymbol, params.feeTier), // 语句
                    generageSvgCurve(params.tickLower, params.tickUpper, params.tickSpacing, params.overRange), // 语句
                    generateSVGPositionDataAndLocationCurve( // 语句
                        params.tokenId.toString(), // 语句
                        params.tickLower, // 语句
                        params.tickUpper // 语句
                    ), // 语句
                    generateSVGRareSparkle(params.tokenId, params.poolAddress), // 语句
                    '</svg>' // 语句
                ) // 语句
            ); // 语句
    } // 结束块

    function generateSVGDefs(SVGParams memory params) private pure returns (string memory svg) { // 开始块
        svg = string( // 赋值或声明
            abi.encodePacked( // 语句
                '<svg width="290" height="500" viewBox="0 0 290 500" xmlns="http://www.w3.org/2000/svg"',
                " xmlns:xlink='http://www.w3.org/1999/xlink'>",
                '<defs>', // 语句
                '<filter id="f1"><feImage result="p0" xlink:href="data:image/svg+xml;base64,', // 赋值或声明
                Base64.encode( // 语句
                    bytes( // 变量声明
                        abi.encodePacked( // 语句
                            "<svg width='290' height='500' viewBox='0 0 290 500' xmlns='http://www.w3.org/2000/svg'><rect width='290px' height='500px' fill='#",
                            params.color0, // 语句
                            "'/></svg>" // 语句
                        ) // 语句
                    ) // 语句
                ), // 语句
                '"/><feImage result="p1" xlink:href="data:image/svg+xml;base64,', // 赋值或声明
                Base64.encode( // 语句
                    bytes( // 变量声明
                        abi.encodePacked( // 语句
                            "<svg width='290' height='500' viewBox='0 0 290 500' xmlns='http://www.w3.org/2000/svg'><circle cx='",
                            params.x1, // 语句
                            "' cy='", // 赋值或声明
                            params.y1, // 语句
                            "' r='120px' fill='#", // 赋值或声明
                            params.color1, // 语句
                            "'/></svg>" // 语句
                        ) // 语句
                    ) // 语句
                ), // 语句
                '"/><feImage result="p2" xlink:href="data:image/svg+xml;base64,', // 赋值或声明
                Base64.encode( // 语句
                    bytes( // 变量声明
                        abi.encodePacked( // 语句
                            "<svg width='290' height='500' viewBox='0 0 290 500' xmlns='http://www.w3.org/2000/svg'><circle cx='",
                            params.x2, // 语句
                            "' cy='", // 赋值或声明
                            params.y2, // 语句
                            "' r='120px' fill='#", // 赋值或声明
                            params.color2, // 语句
                            "'/></svg>" // 语句
                        ) // 语句
                    ) // 语句
                ), // 语句
                '" />', // 语句
                '<feImage result="p3" xlink:href="data:image/svg+xml;base64,', // 赋值或声明
                Base64.encode( // 语句
                    bytes( // 变量声明
                        abi.encodePacked( // 语句
                            "<svg width='290' height='500' viewBox='0 0 290 500' xmlns='http://www.w3.org/2000/svg'><circle cx='",
                            params.x3, // 语句
                            "' cy='", // 赋值或声明
                            params.y3, // 语句
                            "' r='100px' fill='#", // 赋值或声明
                            params.color3, // 语句
                            "'/></svg>" // 语句
                        ) // 语句
                    ) // 语句
                ), // 语句
                '" /><feBlend mode="overlay" in="p0" in2="p1" /><feBlend mode="exclusion" in2="p2" /><feBlend mode="overlay" in2="p3" result="blendOut" /><feGaussianBlur ', // 赋值或声明
                'in="blendOut" stdDeviation="42" /></filter> <clipPath id="corners"><rect width="290" height="500" rx="42" ry="42" /></clipPath>', // 赋值或声明
                '<path id="text-path-a" d="M40 12 H250 A28 28 0 0 1 278 40 V460 A28 28 0 0 1 250 488 H40 A28 28 0 0 1 12 460 V40 A28 28 0 0 1 40 12 z" />', // 赋值或声明
                '<path id="minimap" d="M234 444C234 457.949 242.21 463 253 463" />', // 赋值或声明
                '<filter id="top-region-blur"><feGaussianBlur in="SourceGraphic" stdDeviation="24" /></filter>', // 赋值或声明
                '<linearGradient id="grad-up" x1="1" x2="0" y1="1" y2="0"><stop offset="0.0" stop-color="white" stop-opacity="1" />', // 赋值或声明
                '<stop offset=".9" stop-color="white" stop-opacity="0" /></linearGradient>', // 赋值或声明
                '<linearGradient id="grad-down" x1="0" x2="1" y1="0" y2="1"><stop offset="0.0" stop-color="white" stop-opacity="1" /><stop offset="0.9" stop-color="white" stop-opacity="0" /></linearGradient>', // 赋值或声明
                '<mask id="fade-up" maskContentUnits="objectBoundingBox"><rect width="1" height="1" fill="url(#grad-up)" /></mask>', // 赋值或声明
                '<mask id="fade-down" maskContentUnits="objectBoundingBox"><rect width="1" height="1" fill="url(#grad-down)" /></mask>', // 赋值或声明
                '<mask id="none" maskContentUnits="objectBoundingBox"><rect width="1" height="1" fill="white" /></mask>', // 赋值或声明
                '<linearGradient id="grad-symbol"><stop offset="0.7" stop-color="white" stop-opacity="1" /><stop offset=".95" stop-color="white" stop-opacity="0" /></linearGradient>', // 赋值或声明
                '<mask id="fade-symbol" maskContentUnits="userSpaceOnUse"><rect width="290px" height="200px" fill="url(#grad-symbol)" /></mask></defs>', // 赋值或声明
                '<g clip-path="url(#corners)">', // 赋值或声明
                '<rect fill="', // 赋值或声明
                params.color0, // 语句
                '" x="0px" y="0px" width="290px" height="500px" />', // 赋值或声明
                '<rect style="filter: url(#f1)" x="0px" y="0px" width="290px" height="500px" />', // 赋值或声明
                ' <g style="filter:url(#top-region-blur); transform:scale(1.5); transform-origin:center top;">', // 赋值或声明
                '<rect fill="none" x="0px" y="0px" width="290px" height="500px" />', // 赋值或声明
                '<ellipse cx="50%" cy="0px" rx="180px" ry="120px" fill="#000" opacity="0.85" /></g>', // 赋值或声明
                '<rect x="0" y="0" width="290" height="500" rx="42" ry="42" fill="rgba(0,0,0,0)" stroke="rgba(255,255,255,0.2)" /></g>' // 赋值或声明
            ) // 语句
        ); // 语句
    } // 结束块

    function generateSVGBorderText( // 函数声明
        string memory quoteToken, // 变量声明
        string memory baseToken, // 变量声明
        string memory quoteTokenSymbol, // 变量声明
        string memory baseTokenSymbol // 变量声明
    ) private pure returns (string memory svg) { // 开始块
        svg = string( // 赋值或声明
            abi.encodePacked( // 语句
                '<text text-rendering="optimizeSpeed">', // 赋值或声明
                '<textPath startOffset="-100%" fill="white" font-family="\'Courier New\', monospace" font-size="10px" xlink:href="#text-path-a">', // 赋值或声明
                baseToken, // 语句
                unicode' • ', // 语句
                baseTokenSymbol, // 语句
                ' <animate additive="sum" attributeName="startOffset" from="0%" to="100%" begin="0s" dur="30s" repeatCount="indefinite" />', // 赋值或声明
                '</textPath> <textPath startOffset="0%" fill="white" font-family="\'Courier New\', monospace" font-size="10px" xlink:href="#text-path-a">', // 赋值或声明
                baseToken, // 语句
                unicode' • ', // 语句
                baseTokenSymbol, // 语句
                ' <animate additive="sum" attributeName="startOffset" from="0%" to="100%" begin="0s" dur="30s" repeatCount="indefinite" /> </textPath>', // 赋值或声明
                '<textPath startOffset="50%" fill="white" font-family="\'Courier New\', monospace" font-size="10px" xlink:href="#text-path-a">', // 赋值或声明
                quoteToken, // 语句
                unicode' • ', // 语句
                quoteTokenSymbol, // 语句
                ' <animate additive="sum" attributeName="startOffset" from="0%" to="100%" begin="0s" dur="30s"', // 赋值或声明
                ' repeatCount="indefinite" /></textPath><textPath startOffset="-50%" fill="white" font-family="\'Courier New\', monospace" font-size="10px" xlink:href="#text-path-a">', // 赋值或声明
                quoteToken, // 语句
                unicode' • ', // 语句
                quoteTokenSymbol, // 语句
                ' <animate additive="sum" attributeName="startOffset" from="0%" to="100%" begin="0s" dur="30s" repeatCount="indefinite" /></textPath></text>' // 赋值或声明
            ) // 语句
        ); // 语句
    } // 结束块

    function generateSVGCardMantle( // 函数声明
        string memory quoteTokenSymbol, // 变量声明
        string memory baseTokenSymbol, // 变量声明
        string memory feeTier // 变量声明
    ) private pure returns (string memory svg) { // 开始块
        svg = string( // 赋值或声明
            abi.encodePacked( // 语句
                '<g mask="url(#fade-symbol)"><rect fill="none" x="0px" y="0px" width="290px" height="200px" /> <text y="70px" x="32px" fill="white" font-family="\'Courier New\', monospace" font-weight="200" font-size="36px">', // 赋值或声明
                quoteTokenSymbol, // 语句
                '/', // 语句
                baseTokenSymbol, // 语句
                '</text><text y="115px" x="32px" fill="white" font-family="\'Courier New\', monospace" font-weight="200" font-size="36px">', // 赋值或声明
                feeTier, // 语句
                '</text></g>', // 语句
                '<rect x="16" y="16" width="258" height="468" rx="26" ry="26" fill="rgba(0,0,0,0)" stroke="rgba(255,255,255,0.2)" />' // 赋值或声明
            ) // 语句
        ); // 语句
    } // 结束块

    function generageSvgCurve( // 函数声明
        int24 tickLower, // 语句
        int24 tickUpper, // 语句
        int24 tickSpacing, // 语句
        int8 overRange // 语句
    ) private pure returns (string memory svg) { // 开始块
        string memory fade = overRange == 1 ? '#fade-up' : overRange == -1 ? '#fade-down' : '#none'; // 变量声明
        string memory curve = getCurve(tickLower, tickUpper, tickSpacing); // 变量声明
        svg = string( // 赋值或声明
            abi.encodePacked( // 语句
                '<g mask="url(', // 赋值或声明
                fade, // 语句
                ')"', // 语句
                ' style="transform:translate(72px,189px)">' // 赋值或声明
                '<rect x="-16px" y="-16px" width="180px" height="180px" fill="none" />' // 赋值或声明
                '<path d="', // 赋值或声明
                curve, // 语句
                '" stroke="rgba(0,0,0,0.3)" stroke-width="32px" fill="none" stroke-linecap="round" />', // 赋值或声明
                '</g><g mask="url(', // 赋值或声明
                fade, // 语句
                ')"', // 语句
                ' style="transform:translate(72px,189px)">', // 赋值或声明
                '<rect x="-16px" y="-16px" width="180px" height="180px" fill="none" />', // 赋值或声明
                '<path d="', // 赋值或声明
                curve, // 语句
                '" stroke="rgba(255,255,255,1)" fill="none" stroke-linecap="round" /></g>', // 赋值或声明
                generateSVGCurveCircle(overRange) // 语句
            ) // 语句
        ); // 语句
    } // 结束块

    function getCurve( // 函数声明
        int24 tickLower, // 语句
        int24 tickUpper, // 语句
        int24 tickSpacing // 语句
    ) internal pure returns (string memory curve) { // 开始块
        int24 tickRange = (tickUpper - tickLower) / tickSpacing; // 赋值或声明
        if (tickRange <= 4) { // 开始块
            curve = curve1; // 赋值或声明
        } else if (tickRange <= 8) { // 结束块
            curve = curve2; // 赋值或声明
        } else if (tickRange <= 16) { // 结束块
            curve = curve3; // 赋值或声明
        } else if (tickRange <= 32) { // 结束块
            curve = curve4; // 赋值或声明
        } else if (tickRange <= 64) { // 结束块
            curve = curve5; // 赋值或声明
        } else if (tickRange <= 128) { // 结束块
            curve = curve6; // 赋值或声明
        } else if (tickRange <= 256) { // 结束块
            curve = curve7; // 赋值或声明
        } else { // 结束块
            curve = curve8; // 赋值或声明
        } // 结束块
    } // 结束块

    function generateSVGCurveCircle(int8 overRange) internal pure returns (string memory svg) { // 开始块
        string memory curvex1 = '73'; // 变量声明
        string memory curvey1 = '190'; // 变量声明
        string memory curvex2 = '217'; // 变量声明
        string memory curvey2 = '334'; // 变量声明
        if (overRange == 1 || overRange == -1) { // 开始块
            svg = string( // 赋值或声明
                abi.encodePacked( // 语句
                    '<circle cx="', // 赋值或声明
                    overRange == -1 ? curvex1 : curvex2, // 赋值或声明
                    'px" cy="', // 赋值或声明
                    overRange == -1 ? curvey1 : curvey2, // 赋值或声明
                    'px" r="4px" fill="white" /><circle cx="', // 赋值或声明
                    overRange == -1 ? curvex1 : curvex2, // 赋值或声明
                    'px" cy="', // 赋值或声明
                    overRange == -1 ? curvey1 : curvey2, // 赋值或声明
                    'px" r="24px" fill="none" stroke="white" />' // 赋值或声明
                ) // 语句
            ); // 语句
        } else { // 结束块
            svg = string( // 赋值或声明
                abi.encodePacked( // 语句
                    '<circle cx="', // 赋值或声明
                    curvex1, // 语句
                    'px" cy="', // 赋值或声明
                    curvey1, // 语句
                    'px" r="4px" fill="white" />', // 赋值或声明
                    '<circle cx="', // 赋值或声明
                    curvex2, // 语句
                    'px" cy="', // 赋值或声明
                    curvey2, // 语句
                    'px" r="4px" fill="white" />' // 赋值或声明
                ) // 语句
            ); // 语句
        } // 结束块
    } // 结束块

    function generateSVGPositionDataAndLocationCurve( // 函数声明
        string memory tokenId, // 变量声明
        int24 tickLower, // 语句
        int24 tickUpper // 语句
    ) private pure returns (string memory svg) { // 开始块
        string memory tickLowerStr = tickToString(tickLower); // 变量声明
        string memory tickUpperStr = tickToString(tickUpper); // 变量声明
        uint256 str1length = bytes(tokenId).length + 4; // 赋值或声明
        uint256 str2length = bytes(tickLowerStr).length + 10; // 赋值或声明
        uint256 str3length = bytes(tickUpperStr).length + 10; // 赋值或声明
        (string memory xCoord, string memory yCoord) = rangeLocation(tickLower, tickUpper); // 赋值或声明
        svg = string( // 赋值或声明
            abi.encodePacked( // 语句
                ' <g style="transform:translate(29px, 384px)">', // 赋值或声明
                '<rect width="', // 赋值或声明
                uint256(7 * (str1length + 4)).toString(), // 语句
                'px" height="26px" rx="8px" ry="8px" fill="rgba(0,0,0,0.6)" />', // 赋值或声明
                '<text x="12px" y="17px" font-family="\'Courier New\', monospace" font-size="12px" fill="white"><tspan fill="rgba(255,255,255,0.6)">ID: </tspan>', // 赋值或声明
                tokenId, // 语句
                '</text></g>', // 语句
                ' <g style="transform:translate(29px, 414px)">', // 赋值或声明
                '<rect width="', // 赋值或声明
                uint256(7 * (str2length + 4)).toString(), // 语句
                'px" height="26px" rx="8px" ry="8px" fill="rgba(0,0,0,0.6)" />', // 赋值或声明
                '<text x="12px" y="17px" font-family="\'Courier New\', monospace" font-size="12px" fill="white"><tspan fill="rgba(255,255,255,0.6)">Min Tick: </tspan>', // 赋值或声明
                tickLowerStr, // 语句
                '</text></g>', // 语句
                ' <g style="transform:translate(29px, 444px)">', // 赋值或声明
                '<rect width="', // 赋值或声明
                uint256(7 * (str3length + 4)).toString(), // 语句
                'px" height="26px" rx="8px" ry="8px" fill="rgba(0,0,0,0.6)" />', // 赋值或声明
                '<text x="12px" y="17px" font-family="\'Courier New\', monospace" font-size="12px" fill="white"><tspan fill="rgba(255,255,255,0.6)">Max Tick: </tspan>', // 赋值或声明
                tickUpperStr, // 语句
                '</text></g>' // 语句
                '<g style="transform:translate(226px, 433px)">', // 赋值或声明
                '<rect width="36px" height="36px" rx="8px" ry="8px" fill="none" stroke="rgba(255,255,255,0.2)" />', // 赋值或声明
                '<path stroke-linecap="round" d="M8 9C8.00004 22.9494 16.2099 28 27 28" fill="none" stroke="white" />', // 赋值或声明
                '<circle style="transform:translate3d(', // 赋值或声明
                xCoord, // 语句
                'px, ', // 语句
                yCoord, // 语句
                'px, 0px)" cx="0px" cy="0px" r="4px" fill="white"/></g>' // 赋值或声明
            ) // 语句
        ); // 语句
    } // 结束块

    function tickToString(int24 tick) private pure returns (string memory) { // 开始块
        string memory sign = ''; // 变量声明
        if (tick < 0) { // 开始块
            tick = tick * -1; // 赋值或声明
            sign = '-'; // 赋值或声明
        } // 结束块
        return string(abi.encodePacked(sign, uint256(tick).toString())); // 返回语句
    } // 结束块

    function rangeLocation(int24 tickLower, int24 tickUpper) internal pure returns (string memory, string memory) { // 开始块
        int24 midPoint = (tickLower + tickUpper) / 2; // 赋值或声明
        if (midPoint < -125_000) { // 开始块
            return ('8', '7'); // 返回语句
        } else if (midPoint < -75_000) { // 结束块
            return ('8', '10.5'); // 返回语句
        } else if (midPoint < -25_000) { // 结束块
            return ('8', '14.25'); // 返回语句
        } else if (midPoint < -5_000) { // 结束块
            return ('10', '18'); // 返回语句
        } else if (midPoint < 0) { // 结束块
            return ('11', '21'); // 返回语句
        } else if (midPoint < 5_000) { // 结束块
            return ('13', '23'); // 返回语句
        } else if (midPoint < 25_000) { // 结束块
            return ('15', '25'); // 返回语句
        } else if (midPoint < 75_000) { // 结束块
            return ('18', '26'); // 返回语句
        } else if (midPoint < 125_000) { // 结束块
            return ('21', '27'); // 返回语句
        } else { // 结束块
            return ('24', '27'); // 返回语句
        } // 结束块
    } // 结束块

    function generateSVGRareSparkle(uint256 tokenId, address poolAddress) private pure returns (string memory svg) { // 开始块
        if (isRare(tokenId, poolAddress)) { // 开始块
            svg = string( // 赋值或声明
                abi.encodePacked( // 语句
                    '<g style="transform:translate(226px, 392px)"><rect width="36px" height="36px" rx="8px" ry="8px" fill="none" stroke="rgba(255,255,255,0.2)" />', // 赋值或声明
                    '<g><path style="transform:translate(6px,6px)" d="M12 0L12.6522 9.56587L18 1.6077L13.7819 10.2181L22.3923 6L14.4341 ', // 赋值或声明
                    '11.3478L24 12L14.4341 12.6522L22.3923 18L13.7819 13.7819L18 22.3923L12.6522 14.4341L12 24L11.3478 14.4341L6 22.39', // 语句
                    '23L10.2181 13.7819L1.6077 18L9.56587 12.6522L0 12L9.56587 11.3478L1.6077 6L10.2181 10.2181L6 1.6077L11.3478 9.56587L12 0Z" fill="white" />', // 赋值或声明
                    '<animateTransform attributeName="transform" type="rotate" from="0 18 18" to="360 18 18" dur="10s" repeatCount="indefinite"/></g></g>' // 赋值或声明
                ) // 语句
            ); // 语句
        } else { // 结束块
            svg = ''; // 赋值或声明
        } // 结束块
    } // 结束块

    function isRare(uint256 tokenId, address poolAddress) internal pure returns (bool) { // 开始块
        bytes32 h = keccak256(abi.encodePacked(tokenId, poolAddress)); // 赋值或声明
        return uint256(h) < type(uint256).max / (1 + BitMath.mostSignificantBit(tokenId) * 2); // 返回语句
    } // 结束块
} // 结束块

# Uniswap V3 合约注释导读（主合约 + 核心库）

说明：根据当前代码结构，对“主合约 + core/periphery libraries”做逐文件的功能注释，
用于讲解和快速定位。该文档给出每个文件的职责、关键结构/函数、关键依赖与数据流。

## Core 主合约

### `contracts/uniswapV3/core/UniswapV3Factory.sol`
- 作用：维护 fee tiers、创建/注册池子、控制 owner 权限。
- 核心结构：
  - `owner`：管理员地址，控制 `enableFeeAmount`。
  - `feeAmountTickSpacing`：fee -> tickSpacing。
  - `getPool`：token0/token1/fee -> pool address。
  - `createPool`：校验参数后调用 `UniswapV3PoolDeployer` 部署池子。
- 数据流：
  - 通过 `IUniswapV3PoolDeployer` 在部署时注入 pool 的 immutable 参数。

### `contracts/uniswapV3/core/UniswapV3PoolDeployer.sol`
- 作用：负责部署池合约并在构造前暂存参数（factory/tokens/fee/tickSpacing）。
- 核心结构：
  - `parameters`：部署参数临时存储，供 `UniswapV3Pool` 构造读取。
- 数据流：
  - `deploy` 写入参数 -> `new UniswapV3Pool()` -> pool 读取 `parameters`。

### `contracts/uniswapV3/core/UniswapV3Pool.sol`
- 作用：核心 AMM 状态机。处理 swap/mint/burn/collect/flash 等。
- 核心结构：
  - `slot0`：存放当前价格、tick、观察索引、手续费配置、锁状态。
  - `liquidity`：全局有效流动性。
  - `positions`：position keyed by (owner, tickLower, tickUpper)。
  - `ticks`/`tickBitmap`：tick 初始化状态与流动性净变化。
  - `observations`：时间序列价格/流动性观察数据。
- 关键函数：
  - `initialize`：设置初始 sqrtPrice。
  - `mint`/`burn`/`collect`：LP 头寸生命周期。
  - `swap`：核心定价与流动性更新。
  - `flash`：闪电贷。
  - `snapshotCumulativesInside`：区间统计。
- 关键依赖：
  - `TickMath`/`SqrtPriceMath`/`SwapMath`/`LiquidityMath`/`FullMath` 等库。

### `contracts/uniswapV3/core/NoDelegateCall.sol`
- 作用：阻止 delegatecall 进入敏感函数，避免上下文污染。
- 使用点：`UniswapV3Pool` 中部分函数带 `noDelegateCall` 限制。

## Periphery 主合约

### `contracts/uniswapV3/periphery/NonfungiblePositionManager.sol`
- 作用：将 V3 LP 头寸包装为 ERC721 NFT，提供 mint/increase/decrease/collect。
- 关键结构：
  - `positions`：tokenId -> Position info。
  - `cache`：mint 时缓存参数，减少 stack 压力。
- 关键依赖：
  - `PoolInitializer`、`LiquidityManagement`、`PeripheryPayments` 等 base。
  - `PositionKey`、`PoolAddress` 等库。
  - `NonfungibleTokenPositionDescriptor` 生成 tokenURI。

### `contracts/uniswapV3/periphery/SwapRouter.sol`
- 作用：多路径 swap 路由器（exactInput/exactOutput）。
- 关键结构：
  - `exactInputSingle`/`exactInput`/`exactOutputSingle`/`exactOutput`。
  - 回调 `uniswapV3SwapCallback` 完成支付。
- 关键依赖：
  - `Path` 解析多跳路径。
  - `PeripheryPayments` 处理代币支付/包裹 ETH。

### `contracts/uniswapV3/periphery/lens/Quoter.sol`
- 作用：离链报价（不持久修改状态），通过回调 revert 返回结果。
- 关键结构：
  - `quoteExactInputSingle`/`quoteExactInput` 等。
- 关键依赖：
  - `Path`、`PoolAddress`、`SwapMath`、`TickMath`。

### `contracts/uniswapV3/periphery/lens/QuoterV2.sol`
- 作用：升级版报价，返回更详细的路径统计（如 initialized ticks crossed）。
- 关键依赖：
  - `PoolTicksCounter`。

### `contracts/uniswapV3/periphery/lens/TickLens.sol`
- 作用：读取池子的 tick bitmap 数据，供 UI/工具使用。

### `contracts/uniswapV3/periphery/V3Migrator.sol`
- 作用：从 V2 Pair 迁移资产到 V3 position。
- 关键依赖：
  - `IUniswapV2Pair` interface。
  - `PeripheryPayments` 支付辅助。

### `contracts/uniswapV3/periphery/NonfungibleTokenPositionDescriptor.sol`
- 作用：NFT 元数据与 SVG 图片生成。
- 关键依赖：
  - `NFTDescriptor`、`NFTSVG`、`HexStrings`、`SafeERC20Namer`。

## Core Libraries（核心库）

### 数学与定价
- `FullMath.sol`：512-bit 乘除与精确除法。
- `FixedPoint96.sol`/`FixedPoint128.sol`：定点数常量。
- `SqrtPriceMath.sol`/`SqrtPriceMathPartial.sol`：sqrtPrice 相关计算。
- `SwapMath.sol`：单步 swap 计算（amount/delta/fee）。
- `LiquidityMath.sol`：流动性加减安全计算。
- `UnsafeMath.sol`/`LowGasSafeMath.sol`：受控范围内的加减乘除。
- `SafeCast.sol`：安全类型转换。
- `TickMath.sol`：tick 与 sqrtPrice 转换。

### tick 与 position
- `Tick.sol`：tick 的净流动性与费用累计管理。
- `TickBitmap.sol`：tick 初始化 bitmap。
- `Position.sol`：LP position 的 fees/liquidity 计算。

### 预言机
- `Oracle.sol`：写入/读取时间序列观测数据。

### 工具类
- `BitMath.sol`：MSB/LSB 位运算。
- `TransferHelper.sol`：安全 token 转账包装。

## Periphery Libraries（周边库）

- `Path.sol`：多跳路径编码/解码。
- `PoolAddress.sol`：根据 factory+tokens+fee 计算 pool 地址。
- `CallbackValidation.sol`：回调调用者校验。
- `LiquidityAmounts.sol`：根据价格区间计算流动性/数量。
- `PositionKey.sol`：position key 计算。
- `PositionValue.sol`：position 价值计算。
- `PoolTicksCounter.sol`：统计跨越的 initialized ticks 数量。
- `OracleLibrary.sol`：读取历史 tick/price 等工具函数。
- `ChainId.sol`：链 ID 获取。
- `BytesLib.sol`：bytes 操作。
- `HexStrings.sol`：十六进制字符串处理。
- `NFTDescriptor.sol`/`NFTSVG.sol`：NFT 元数据与 SVG 生成。
- `TokenRatioSortOrder.sol`：token 顺序排序工具。
- `TransferHelper.sol`：安全 transfer/approve。

## Support Libraries

- `contracts/uniswapV3/lib/libraries/SafeERC20Namer.sol`：读取 token 名称/符号的容错工具。
- `contracts/uniswapV3/lib/libraries/AddressStringUtil.sol`：地址转字符串。
- `contracts/uniswapV3/v2-core/interfaces/IUniswapV2Pair.sol`：V2 Pair 接口。

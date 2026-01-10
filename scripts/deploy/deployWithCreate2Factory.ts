import { ethers, upgrades } from 'hardhat';

async function main() {
  const FACTORY_ADDRESS = process.env.CREATE2_FACTORY_ADDRESS || '';
  const CONTRACT_NAME = 'CounterUUPS';
  const INIT_ARGS: any[] = [];
  
  const [deployer] = await ethers.getSigners();
  console.log('部署账户:', deployer.address);
  
  const randomPartImpl = ethers.zeroPadValue('0x111111111111', 12);
  const randomPartProxy = ethers.zeroPadValue('0x222222222222', 12);
  
  const implSalt = ethers.concat([
    ethers.zeroPadValue(deployer.address, 20),
    randomPartImpl
  ]);
  
  const proxySalt = ethers.concat([
    ethers.zeroPadValue(deployer.address, 20),
    randomPartProxy
  ]);
  
  console.log('实现合约 Salt:', ethers.hexlify(implSalt));
  console.log('代理合约 Salt:', ethers.hexlify(proxySalt));
  
  // 获取合约工厂
  const ContractFactory = await ethers.getContractFactory(CONTRACT_NAME);
  
  // 使用 upgrades.deployProxy 并传入 create2Factory 选项
  const create2Config = {
    address: FACTORY_ADDRESS,
    salt: proxySalt,          // 代理合约的 salt
    implSalt: implSalt,       // 实现合约的 salt
    deployImpl: true,         // 实现合约也用 CREATE2 部署
  };
  
  console.log('CREATE2 配置:', {
    ...create2Config,
    salt: ethers.hexlify(create2Config.salt),
    implSalt: ethers.hexlify(create2Config.implSalt),
  });
  
  const contract = await upgrades.deployProxy(
    ContractFactory,
    INIT_ARGS,
    {
      initializer: 'initialize',
      kind: 'uups',
      ...( { create2Factory: create2Config } as any ),
    }
  );
  
  await contract.waitForDeployment();
  const proxyAddress = await contract.getAddress();
  
  // 获取实现合约地址
  let implementationAddress;
  try {
    implementationAddress = await upgrades.erc1967.getImplementationAddress(proxyAddress);
  } catch (error) {
    console.log('通过 upgrades.erc1967 获取实现地址失败，尝试手动读取...');
    const implementationSlot = '0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc';
    const rawImplementationAddress = await ethers.provider.getStorage(proxyAddress, implementationSlot);
    implementationAddress = '0x' + rawImplementationAddress.slice(-40);
  }
  
  console.log('实现合约地址:', implementationAddress);
  console.log('代理合约地址:', proxyAddress);
  
}

// 如果直接运行此脚本
if (require.main === module) {
  main()
    .then(() => process.exit(0))
    .catch((error) => {
      console.error(' 部署失败:', error);
      process.exit(1);
    });
}

export default main;


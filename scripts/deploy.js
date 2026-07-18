import "dotenv/config";
import { ethers } from "ethers";
import { readFileSync } from "fs";

const RPC = process.env.ARC_RPC_URL || "https://rpc.testnet.arc.network";
const PRIVATE_KEY = process.env.PRIVATE_KEY;

const ARTIFACT_MAP = {
  'SwapFactory': 'SwapFactory.sol/SwapFactory.json',
  'SwapRouter': 'SwapRouter.sol/SwapRouter.json',
  'TestWETH': 'TestTokenA.sol/TestWETH.json',
  'TestDAI': 'TestTokenB.sol/TestDAI.json',
  'TestWBTC': 'TestTokenC.sol/TestWBTC.json',
  'TestUSDT': 'TestTokenD.sol/TestUSDT.json',
};

function loadArtifact(name) {
  const raw = readFileSync(`./artifacts/contracts/${ARTIFACT_MAP[name]}`, "utf-8");
  return JSON.parse(raw);
}

async function main() {
  const provider = new ethers.JsonRpcProvider(RPC);
  const wallet = new ethers.Wallet(PRIVATE_KEY, provider);
  console.log("Deploying with:", wallet.address);
  console.log("Balance:", ethers.formatEther(await provider.getBalance(wallet.address)), "USDC");

  // Deploy Factory
  const factoryArt = loadArtifact("SwapFactory");
  const Factory = new ethers.ContractFactory(factoryArt.abi, factoryArt.bytecode, wallet);
  console.log("\nDeploying SwapFactory...");
  const factory = await Factory.deploy(wallet.address);
  await factory.waitForDeployment();
  const factoryAddr = await factory.getAddress();
  console.log("SwapFactory:", factoryAddr);

  // Deploy Router
  const routerArt = loadArtifact("SwapRouter");
  const Router = new ethers.ContractFactory(routerArt.abi, routerArt.bytecode, wallet);
  console.log("Deploying SwapRouter...");
  const router = await Router.deploy(factoryAddr);
  await router.waitForDeployment();
  const routerAddr = await router.getAddress();
  console.log("SwapRouter:", routerAddr);

  // Deploy Test Tokens
  const wethArt = loadArtifact("TestWETH");
  const WETH = new ethers.ContractFactory(wethArt.abi, wethArt.bytecode, wallet);
  console.log("Deploying WETH...");
  const weth = await WETH.deploy();
  await weth.waitForDeployment();
  const wethAddr = await weth.getAddress();
  console.log("WETH:", wethAddr);

  const daiArt = loadArtifact("TestDAI");
  const DAI = new ethers.ContractFactory(daiArt.abi, daiArt.bytecode, wallet);
  console.log("Deploying DAI...");
  const dai = await DAI.deploy();
  await dai.waitForDeployment();
  const daiAddr = await dai.getAddress();
  console.log("DAI:", daiAddr);

  const wbtcArt = loadArtifact("TestWBTC");
  const WBTC_F = new ethers.ContractFactory(wbtcArt.abi, wbtcArt.bytecode, wallet);
  console.log("Deploying WBTC...");
  const wbtc = await WBTC_F.deploy();
  await wbtc.waitForDeployment();
  const wbtcAddr = await wbtc.getAddress();
  console.log("WBTC:", wbtcAddr);

  const usdtArt = loadArtifact("TestUSDT");
  const USDT_F = new ethers.ContractFactory(usdtArt.abi, usdtArt.bytecode, wallet);
  console.log("Deploying USDT...");
  const usdt = await USDT_F.deploy();
  await usdt.waitForDeployment();
  const usdtAddr = await usdt.getAddress();
  console.log("USDT:", usdtAddr);

  // Create pairs
  console.log("\nCreating trading pairs...");
  const factoryContract = new ethers.Contract(factoryAddr, factoryArt.abi, wallet);

  let tx = await factoryContract.createPair(wethAddr, daiAddr);
  await tx.wait();
  console.log("WETH/DAI Pair:", await factoryContract.getPair(wethAddr, daiAddr));

  tx = await factoryContract.createPair(wethAddr, wbtcAddr);
  await tx.wait();
  console.log("WETH/WBTC Pair:", await factoryContract.getPair(wethAddr, wbtcAddr));

  tx = await factoryContract.createPair(daiAddr, usdtAddr);
  await tx.wait();
  console.log("DAI/USDT Pair:", await factoryContract.getPair(daiAddr, usdtAddr));

  tx = await factoryContract.createPair(wethAddr, usdtAddr);
  await tx.wait();
  console.log("WETH/USDT Pair:", await factoryContract.getPair(wethAddr, usdtAddr));

  console.log("\n=== Deployment Complete ===");
  console.log(`FACTORY: '${factoryAddr}'`);
  console.log(`ROUTER: '${routerAddr}'`);
  console.log(`WETH: '${wethAddr}'`);
  console.log(`DAI: '${daiAddr}'`);
  console.log(`WBTC: '${wbtcAddr}'`);
  console.log(`USDT: '${usdtAddr}'`);

  const finalBalance = await provider.getBalance(wallet.address);
  console.log("\nRemaining balance:", ethers.formatEther(finalBalance), "USDC");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});

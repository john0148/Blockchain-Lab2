import { HardhatRuntimeEnvironment } from "hardhat/types";
import { DeployFunction } from "hardhat-deploy/types";
import { Contract } from "ethers";

/**
 * Deploys a contract named "Vendor" using the deployer account and
 * constructor arguments set to the deployer address
 *
 * @param hre HardhatRuntimeEnvironment object.
 */
const deployVendor: DeployFunction = async function (hre: HardhatRuntimeEnvironment) {
  /*
    On localhost, the deployer account is the one that comes with Hardhat, which is already funded.

    When deploying to live networks (e.g `yarn deploy --network goerli`), the deployer account
    should have sufficient balance to pay for the gas fees for contract creation.

    You can generate a random account with `yarn generate` which will fill DEPLOYER_PRIVATE_KEY
    with a random private key in the .env file (then used on hardhat.config.ts)
    You can run the `yarn account` command to check your balance in every network.
  */
  
  // Deploy Vendor
  const { deployer } = await hre.getNamedAccounts();
  const { deploy } = hre.deployments;
  
  const yourToken = await hre.ethers.getContract<Contract>("YourToken", deployer);
  const yourTokenAddress = await yourToken.getAddress();
  
  console.log("\n🚀 Deploying Vendor contract...\n");
  
  await deploy("Vendor", {
    from: deployer,
    // Contract constructor arguments
    args: [yourTokenAddress],
    log: true,
    // autoMine: can be passed to the deploy function to make the deployment process faster on local networks by
    // automatically mining the contract deployment transaction. There is no effect on live networks.
    autoMine: true,
  });
  
  const vendor = await hre.ethers.getContract<Contract>("Vendor", deployer);
  const vendorAddress = await vendor.getAddress();
  
  console.log("✅ Vendor deployed at:", vendorAddress);
  
  // Transfer tokens to Vendor
  console.log("\n🏵  Sending all 1000 tokens to the vendor...\n");
  await yourToken.transfer(vendorAddress, hre.ethers.parseEther("1000"));
  console.log("✅ 1000 tokens transferred to Vendor");
  
  // Transfer contract ownership to your frontend address
  console.log("\n🤹 Transferring ownership to frontend address...\n");
  const frontendAddress = "0x58c28872Fe0D7E4D00913439e04d41dF3EB8D93F";
  await vendor.transferOwnership(frontendAddress);
  console.log("✅ Ownership transferred to:", frontendAddress);
  
  console.log("\n🎉 Vendor deployment complete!");
  console.log("📍 Vendor address:", vendorAddress);
  console.log("🪙 Vendor token balance: 1000 tokens");
  console.log("👤 Vendor owner:", frontendAddress);
  console.log("\n");
};

export default deployVendor;

// Tags are useful if you have multiple deploy files and only want to run one of them.
// e.g. yarn deploy --tags Vendor
deployVendor.tags = ["Vendor"];

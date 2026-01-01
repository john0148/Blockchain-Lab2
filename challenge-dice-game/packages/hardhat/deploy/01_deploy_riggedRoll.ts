import { HardhatRuntimeEnvironment } from "hardhat/types";
import { DeployFunction } from "hardhat-deploy/types";
import { ethers } from "hardhat/";
import { DiceGame, RiggedRoll } from "../typechain-types";

const deployRiggedRoll: DeployFunction = async function (hre: HardhatRuntimeEnvironment) {
  const { deployer } = await hre.getNamedAccounts();
  const { deploy } = hre.deployments;

  const diceGame: DiceGame = await ethers.getContract("DiceGame");
  const diceGameAddress = await diceGame.getAddress();

  // Deploy RiggedRoll contract
  await deploy("RiggedRoll", {
    from: deployer,
    log: true,
    args: [diceGameAddress],
    autoMine: true,
  });

  const riggedRoll: RiggedRoll = await ethers.getContract("RiggedRoll", deployer);

  // Get the deployer's signer to get their address
  const accounts = await hre.ethers.getSigners();
  const deployerAddress = accounts[0].address;

  console.log("Deployer address:", deployerAddress);

  // Transfer ownership to the deployer (which is already the owner from constructor)
  // But if you want to transfer to a different address, replace deployerAddress with "Your Address"
  try {
    const currentOwner = await riggedRoll.owner();
    console.log("Current owner:", currentOwner);
    
    if (currentOwner.toLowerCase() !== deployerAddress.toLowerCase()) {
      await riggedRoll.transferOwnership(deployerAddress);
      console.log("Ownership transferred to:", deployerAddress);
    } else {
      console.log("Deployer is already the owner");
    }
  } catch (err) {
    console.log("Error in ownership transfer:", err);
  }
};

export default deployRiggedRoll;

deployRiggedRoll.tags = ["RiggedRoll"];

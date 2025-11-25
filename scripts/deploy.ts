import hre from "hardhat";

async function main() {
  // get the deployer account from your configured accounts
  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);

  const FlashloanArbitrage = await hre.ethers.getContractFactory("FlashloanArbitrage");
  const contract = await FlashloanArbitrage.deploy(); // add constructor args if needed

  await contract.deployed();
  console.log("FlashloanArbitrage deployed to:", contract.address);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
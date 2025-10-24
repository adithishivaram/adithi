const hre = require("hardhat");

async function main() {
  const MusicRoyalties = await hre.ethers.getContractFactory("MusicRoyalties");
  const musicRoyalties = await MusicRoyalties.deploy();

  await musicRoyalties.deployed();

  console.log("MusicRoyalties deployed to:", musicRoyalties.address);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });

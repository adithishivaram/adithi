const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MusicRoyalties", function () {
  let musicRoyalties;
  let owner;
  let artist;
  let producer;
  let distributor;

  beforeEach(async function () {
    [owner, artist, producer, distributor] = await ethers.getSigners();
    const MusicRoyalties = await ethers.getContractFactory("MusicRoyalties");
    musicRoyalties = await MusicRoyalties.deploy();
    await musicRoyalties.deployed();
  });

  it("Should register a song", async function () {
    await musicRoyalties.connect(artist).registerSong(
      "My Song",
      "John Doe",
      "My Album"
    );
    
    const song = await musicRoyalties.getSong(0);
    expect(song.title).to.equal("My Song");
    expect(song.artist).to.equal("John Doe");
  });

  it("Should add royalty holders", async function () {
    await musicRoyalties.connect(artist).registerSong(
      "My Song",
      "John Doe",
      "My Album"
    );
    
    await musicRoyalties.connect(artist).addRoyaltyHolder(
      0,
      artist.address,
      7000, // 70%
      "Artist"
    );
    
    await musicRoyalties.connect(artist).addRoyaltyHolder(
      0,
      producer.address,
      3000, // 30%
      "Producer"
    );
    
    const holders = await musicRoyalties.getSongRoyaltyHolders(0);
    expect(holders.length).to.equal(2);
    expect(holders[0].percentage).to.equal(7000);
    expect(holders[1].percentage).to.equal(3000);
  });

  it("Should distribute royalties", async function () {
    await musicRoyalties.connect(artist).registerSong(
      "My Song",
      "John Doe",
      "My Album"
    );
    
    await musicRoyalties.connect(artist).addRoyaltyHolder(
      0,
      artist.address,
      7000, // 70%
      "Artist"
    );
    
    await musicRoyalties.connect(artist).addRoyaltyHolder(
      0,
      producer.address,
      3000, // 30%
      "Producer"
    );
    
    await musicRoyalties.authorizeDistributor(distributor.address);
    
    await musicRoyalties.connect(distributor).distributeRoyalties(
      0,
      0, // Streaming
      ethers.utils.parseEther("1000"), // 1000 ETH
      "Spotify"
    );
    
    const distribution = await musicRoyalties.getDistribution(0);
    expect(distribution.songId).to.equal(0);
    expect(distribution.totalAmount).to.equal(ethers.utils.parseEther("1000"));
    expect(distribution.royaltyType).to.equal(0); // Streaming
  });

  it("Should execute distribution payments", async function () {
    await musicRoyalties.connect(artist).registerSong(
      "My Song",
      "John Doe",
      "My Album"
    );
    
    await musicRoyalties.connect(artist).addRoyaltyHolder(
      0,
      artist.address,
      7000, // 70%
      "Artist"
    );
    
    await musicRoyalties.connect(artist).addRoyaltyHolder(
      0,
      producer.address,
      3000, // 30%
      "Producer"
    );
    
    await musicRoyalties.authorizeDistributor(distributor.address);
    
    await musicRoyalties.connect(distributor).distributeRoyalties(
      0,
      0, // Streaming
      ethers.utils.parseEther("1000"), // 1000 ETH
      "Spotify"
    );
    
    // Send ETH to contract for payments
    await owner.sendTransaction({
      to: musicRoyalties.address,
      value: ethers.utils.parseEther("1000")
    });
    
    await musicRoyalties.connect(distributor).executeDistribution(0);
    
    const distribution = await musicRoyalties.getDistribution(0);
    expect(distribution.status).to.equal(1); // Completed
  });

  it("Should prevent unauthorized distribution", async function () {
    await musicRoyalties.connect(artist).registerSong(
      "My Song",
      "John Doe",
      "My Album"
    );
    
    await expect(musicRoyalties.connect(distributor).distributeRoyalties(
      0,
      0, // Streaming
      ethers.utils.parseEther("1000"),
      "Spotify"
    )).to.be.revertedWith("Not authorized distributor");
  });
});

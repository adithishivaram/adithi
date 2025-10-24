// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

contract MusicRoyalties {
    address public owner;
    uint256 public songId;
    uint256 public distributionId;
    
    enum RoyaltyType { Streaming, Download, Performance, Sync }
    enum DistributionStatus { Pending, Completed, Failed }
    
    struct Song {
        uint256 id;
        string title;
        string artist;
        string album;
        uint256 totalRoyalties;
        uint256 distributedRoyalties;
        bool active;
        uint256 createdAt;
    }
    
    struct RoyaltyHolder {
        address holder;
        uint256 percentage; // in basis points (10000 = 100%)
        string role; // "Artist", "Producer", "Songwriter", etc.
    }
    
    struct RoyaltyDistribution {
        uint256 id;
        uint256 songId;
        RoyaltyType royaltyType;
        uint256 totalAmount;
        uint256 timestamp;
        DistributionStatus status;
        string source; // "Spotify", "Apple Music", etc.
    }
    
    struct Payment {
        uint256 distributionId;
        address recipient;
        uint256 amount;
        bool paid;
    }
    
    mapping(uint256 => Song) public songs;
    mapping(uint256 => RoyaltyHolder[]) public songRoyaltyHolders;
    mapping(uint256 => RoyaltyDistribution) public distributions;
    mapping(uint256 => Payment[]) public distributionPayments;
    mapping(address => uint256[]) public userSongs;
    mapping(address => uint256[]) public userDistributions;
    mapping(address => bool) public authorizedDistributors;
    
    event SongRegistered(uint256 indexed songId, string title, string artist);
    event RoyaltyHolderAdded(uint256 indexed songId, address holder, uint256 percentage, string role);
    event RoyaltyDistributed(uint256 indexed distributionId, uint256 songId, uint256 totalAmount, RoyaltyType royaltyType);
    event PaymentMade(uint256 indexed distributionId, address recipient, uint256 amount);
    
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner");
        _;
    }
    
    modifier onlyAuthorizedDistributor() {
        require(authorizedDistributors[msg.sender], "Not authorized distributor");
        _;
    }
    
    constructor() {
        owner = msg.sender;
    }
    
    function registerSong(
        string memory _title,
        string memory _artist,
        string memory _album
    ) external returns (uint256) {
        songs[songId] = Song({
            id: songId,
            title: _title,
            artist: _artist,
            album: _album,
            totalRoyalties: 0,
            distributedRoyalties: 0,
            active: true,
            createdAt: block.timestamp
        });
        
        userSongs[msg.sender].push(songId);
        
        emit SongRegistered(songId, _title, _artist);
        return songId++;
    }
    
    function addRoyaltyHolder(
        uint256 _songId,
        address _holder,
        uint256 _percentage,
        string memory _role
    ) external {
        require(_songId < songId, "Invalid song ID");
        require(_holder != address(0), "Invalid holder address");
        require(_percentage > 0, "Percentage must be greater than 0");
        
        // Check if total percentage doesn't exceed 100%
        uint256 totalPercentage = _percentage;
        for (uint256 i = 0; i < songRoyaltyHolders[_songId].length; i++) {
            totalPercentage += songRoyaltyHolders[_songId][i].percentage;
        }
        require(totalPercentage <= 10000, "Total percentage cannot exceed 100%");
        
        songRoyaltyHolders[_songId].push(RoyaltyHolder({
            holder: _holder,
            percentage: _percentage,
            role: _role
        }));
        
        emit RoyaltyHolderAdded(_songId, _holder, _percentage, _role);
    }
    
    function distributeRoyalties(
        uint256 _songId,
        RoyaltyType _royaltyType,
        uint256 _totalAmount,
        string memory _source
    ) external onlyAuthorizedDistributor returns (uint256) {
        require(_songId < songId, "Invalid song ID");
        require(_totalAmount > 0, "Amount must be greater than 0");
        require(songs[_songId].active, "Song not active");
        
        distributions[distributionId] = RoyaltyDistribution({
            id: distributionId,
            songId: _songId,
            royaltyType: _royaltyType,
            totalAmount: _totalAmount,
            timestamp: block.timestamp,
            status: DistributionStatus.Pending,
            source: _source
        });
        
        // Calculate payments for each royalty holder
        RoyaltyHolder[] memory holders = songRoyaltyHolders[_songId];
        for (uint256 i = 0; i < holders.length; i++) {
            uint256 paymentAmount = (_totalAmount * holders[i].percentage) / 10000;
            
            distributionPayments[distributionId].push(Payment({
                distributionId: distributionId,
                recipient: holders[i].holder,
                amount: paymentAmount,
                paid: false
            }));
        }
        
        // Update song statistics
        songs[_songId].totalRoyalties += _totalAmount;
        
        emit RoyaltyDistributed(distributionId, _songId, _totalAmount, _royaltyType);
        return distributionId++;
    }
    
    function executeDistribution(uint256 _distributionId) external onlyAuthorizedDistributor {
        require(_distributionId < distributionId, "Invalid distribution ID");
        RoyaltyDistribution storage distribution = distributions[_distributionId];
        require(distribution.status == DistributionStatus.Pending, "Distribution not pending");
        
        distribution.status = DistributionStatus.Completed;
        
        // Execute payments
        Payment[] storage payments = distributionPayments[_distributionId];
        for (uint256 i = 0; i < payments.length; i++) {
            if (!payments[i].paid) {
                payments[i].paid = true;
                payable(payments[i].recipient).transfer(payments[i].amount);
                emit PaymentMade(_distributionId, payments[i].recipient, payments[i].amount);
            }
        }
        
        // Update song statistics
        songs[distribution.songId].distributedRoyalties += distribution.totalAmount;
    }
    
    function authorizeDistributor(address _distributor) external onlyOwner {
        authorizedDistributors[_distributor] = true;
    }
    
    function deauthorizeDistributor(address _distributor) external onlyOwner {
        authorizedDistributors[_distributor] = false;
    }
    
    function getSong(uint256 _songId) external view returns (
        uint256 id,
        string memory title,
        string memory artist,
        string memory album,
        uint256 totalRoyalties,
        uint256 distributedRoyalties,
        bool active,
        uint256 createdAt
    ) {
        require(_songId < songId, "Invalid song ID");
        Song memory song = songs[_songId];
        return (
            song.id,
            song.title,
            song.artist,
            song.album,
            song.totalRoyalties,
            song.distributedRoyalties,
            song.active,
            song.createdAt
        );
    }
    
    function getSongRoyaltyHolders(uint256 _songId) external view returns (RoyaltyHolder[] memory) {
        return songRoyaltyHolders[_songId];
    }
    
    function getDistribution(uint256 _distributionId) external view returns (
        uint256 id,
        uint256 songId,
        RoyaltyType royaltyType,
        uint256 totalAmount,
        uint256 timestamp,
        DistributionStatus status,
        string memory source
    ) {
        require(_distributionId < distributionId, "Invalid distribution ID");
        RoyaltyDistribution memory distribution = distributions[_distributionId];
        return (
            distribution.id,
            distribution.songId,
            distribution.royaltyType,
            distribution.totalAmount,
            distribution.timestamp,
            distribution.status,
            distribution.source
        );
    }
    
    function getDistributionPayments(uint256 _distributionId) external view returns (Payment[] memory) {
        return distributionPayments[_distributionId];
    }
    
    function getUserSongs(address _user) external view returns (uint256[] memory) {
        return userSongs[_user];
    }
    
    function getUserDistributions(address _user) external view returns (uint256[] memory) {
        return userDistributions[_user];
    }
    
    receive() external payable {}
}

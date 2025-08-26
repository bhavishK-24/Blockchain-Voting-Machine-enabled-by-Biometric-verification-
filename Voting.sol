// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable2Step.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";

contract VotingMachine is Ownable2Step, Pausable {
    constructor(address initialOwner) Ownable(initialOwner) {}

    struct Candidate {
        uint256 id;
        string name;
        uint256 voteCount;
    }

    mapping(uint256 => Candidate) public candidates;
    uint256 public candidatesCount;

    // Track if a fingerprint voter (hashed) has voted
    mapping(bytes32 => bool) public hasVoted;

    bool public votingStarted;
    bool public votingEnded;

    event CandidateAdded(uint256 id, string name);
    event VoteCast(bytes32 voterId, uint256 candidateId);
    event VotingStarted();
    event VotingEnded();
    event EmergencyPaused(address admin);
    event EmergencyUnpaused(address admin);

    modifier onlyWhileActive() {
        require(votingStarted && !votingEnded, "Voting is not active");
        _;
    }

    // Add candidates
    function addCandidate(string memory _name) public onlyOwner whenNotPaused {
        candidatesCount++;
        candidates[candidatesCount] = Candidate(candidatesCount, _name, 0);
        emit CandidateAdded(candidatesCount, _name);
    }

    // Start voting
    function startVoting() public onlyOwner whenNotPaused {
        require(!votingStarted, "Voting already started");
        votingStarted = true;
        emit VotingStarted();
    }

    // End voting
    function endVoting() public onlyOwner whenNotPaused {
        require(votingStarted, "Voting has not started");
        require(!votingEnded, "Voting already ended");
        votingEnded = true;
        emit VotingEnded();
    }

    // Cast vote using fingerprint hash
    function vote(bytes32 voterId, uint256 _candidateId) public onlyWhileActive whenNotPaused {
        require(!hasVoted[voterId], "This fingerprint has already voted");
        require(_candidateId > 0 && _candidateId <= candidatesCount, "Invalid candidate");

        hasVoted[voterId] = true;
        candidates[_candidateId].voteCount += 1;

        emit VoteCast(voterId, _candidateId);
    }

    // Pause/unpause
    function pause() public onlyOwner {
        _pause();
        emit EmergencyPaused(msg.sender);
    }

    function unpause() public onlyOwner {
        _unpause();
        emit EmergencyUnpaused(msg.sender);
    }

    // Get all candidates
    function getAllCandidates() public view returns (Candidate[] memory) {
        Candidate[] memory all = new Candidate[](candidatesCount);
        for (uint256 i = 1; i <= candidatesCount; i++) {
            all[i-1] = candidates[i];
        }
        return all;
    }

    // Get winner
    function getWinner() public view returns (uint256 winnerId, string memory winnerName, uint256 winnerVotes) {
        require(votingEnded, "Voting has not ended yet");
        uint256 highestVotes = 0;
        uint256 winningCandidateId = 0;

        for (uint256 i = 1; i <= candidatesCount; i++) {
            if (candidates[i].voteCount > highestVotes) {
                highestVotes = candidates[i].voteCount;
                winningCandidateId = i;
            }
        }

        return (winningCandidateId, candidates[winningCandidateId].name, highestVotes);
    }

    // Get candidate votes
    function getCandidateVotes(uint256 _candidateId) public view returns (uint256) {
        return candidates[_candidateId].voteCount;
    }

    // Check if a fingerprint has already voted
    function hasFingerprintVoted(bytes32 voterId) public view returns (bool) {
        return hasVoted[voterId];
    }
}
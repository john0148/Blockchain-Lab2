// SPDX-License-Identifier: MIT
pragma solidity 0.8.20; //Do not change the solidity version as it negatively impacts submission grading

import "hardhat/console.sol";
import "./ExampleExternalContract.sol";

contract Staker {
    ExampleExternalContract public exampleExternalContract;

    // Mapping to track individual balances
    mapping(address => uint256) public balances;

    // Threshold required to consider staking successful (1 ETH)
    uint256 public constant threshold = 1 ether;

    // Deadline for staking (30 seconds after deployment for testing, should be 72 hours for production)
    uint256 public deadline = block.timestamp + 30 seconds;

    // Flag to track if withdraw is open (when threshold is not met after deadline)
    bool public openForWithdraw = false;

    // Event to track staking activities
    event Stake(address indexed staker, uint256 amount);

    // Modifier to check if ExampleExternalContract is not completed yet
    modifier notCompleted() {
        require(!exampleExternalContract.completed(), "Staking process already completed");
        _;
    }

    constructor(address exampleExternalContractAddress) {
        exampleExternalContract = ExampleExternalContract(exampleExternalContractAddress);
    }

    // Payable function to allow users to stake ETH
    function stake() public payable notCompleted {
        // Update the sender's balance
        balances[msg.sender] += msg.value;
        
        // Emit the Stake event
        emit Stake(msg.sender, msg.value);
    }

    // Function to execute the staking logic after deadline
    function execute() public notCompleted {
        // Check if the deadline has passed
        require(block.timestamp >= deadline, "Deadline has not passed yet");

        // Check if the threshold is met
        if (address(this).balance >= threshold) {
            // Transfer all funds to ExampleExternalContract and mark as complete
            exampleExternalContract.complete{value: address(this).balance}();
        } else {
            // If threshold is not met, allow withdrawals
            openForWithdraw = true;
        }
    }

    // Function to allow users to withdraw their funds if threshold was not met
    function withdraw() public notCompleted {
        // Check if withdrawals are open
        require(openForWithdraw, "Withdrawals are not open");
        
        // Get the user's balance
        uint256 userBalance = balances[msg.sender];
        
        // Check if user has funds to withdraw
        require(userBalance > 0, "No balance to withdraw");
        
        // Reset the user's balance before transferring (Checks-Effects-Interactions pattern)
        balances[msg.sender] = 0;
        
        // Transfer the funds back to the user
        (bool sent, ) = msg.sender.call{value: userBalance}("");
        require(sent, "Failed to send Ether");
    }

    // View function to return time left until deadline
    function timeLeft() public view returns (uint256) {
        if (block.timestamp >= deadline) {
            return 0;
        } else {
            return deadline - block.timestamp;
        }
    }

    // Receive function to accept ETH sent directly to contract and call stake()
    receive() external payable {
        stake();
    }
}

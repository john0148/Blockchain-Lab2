pragma solidity 0.8.20; //Do not change the solidity version as it negatively impacts submission grading
// SPDX-License-Identifier: MIT

import "@openzeppelin/contracts/access/Ownable.sol";
import "./YourToken.sol";

contract Vendor is Ownable {
    // Events
    event BuyTokens(address buyer, uint256 amountOfETH, uint256 amountOfTokens);
    event SellTokens(address seller, uint256 amountOfTokens, uint256 amountOfETH);

    // Token contract reference
    YourToken public yourToken;
    
    // Price: 100 tokens per 1 ETH
    uint256 public constant tokensPerEth = 100;

    constructor(address tokenAddress) Ownable(msg.sender) {
        yourToken = YourToken(tokenAddress);
    }

    /**
     * @notice Buy tokens by sending ETH
     * @dev Payable function that calculates token amount based on ETH sent
     */
    function buyTokens() public payable {
        // Calculate the amount of tokens to buy
        uint256 amountOfTokens = msg.value * tokensPerEth;
        
        // Transfer tokens to the buyer
        yourToken.transfer(msg.sender, amountOfTokens);
        
        // Emit the BuyTokens event
        emit BuyTokens(msg.sender, msg.value, amountOfTokens);
    }

    /**
     * @notice Sell tokens back to the vendor for ETH
     * @dev User must approve the vendor to spend tokens first
     * @param amount The amount of tokens to sell
     */
    function sellTokens(uint256 amount) public {
        // Check that amount is greater than 0
        require(amount > 0, "Amount must be greater than zero");
        
        // Check that user has approved enough tokens
        uint256 allowance = yourToken.allowance(msg.sender, address(this));
        require(allowance >= amount, "Check the token allowance");
        
        // Calculate the amount of ETH to return
        uint256 amountOfETH = amount / tokensPerEth;
        
        // Check that vendor has enough ETH
        require(address(this).balance >= amountOfETH, "Vendor out of ETH");
        
        // Transfer tokens from user to vendor using transferFrom
        yourToken.transferFrom(msg.sender, address(this), amount);
        
        // Send ETH to the user
        (bool sent, ) = msg.sender.call{value: amountOfETH}("");
        require(sent, "Failed to send ETH to user");
        
        // Emit the SellTokens event
        emit SellTokens(msg.sender, amount, amountOfETH);
    }

    /**
     * @notice Withdraw all ETH from the vendor (only owner)
     * @dev Uses the onlyOwner modifier from Ownable
     */
    function withdraw() public onlyOwner {
        uint256 ownerBalance = address(this).balance;
        require(ownerBalance > 0, "Owner has no balance to withdraw");
        
        (bool sent, ) = msg.sender.call{value: ownerBalance}("");
        require(sent, "Failed to send user balance back to the owner");
    }
}

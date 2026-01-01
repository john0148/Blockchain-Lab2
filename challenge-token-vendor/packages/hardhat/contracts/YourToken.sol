pragma solidity 0.8.20; //Do not change the solidity version as it negatively impacts submission grading
// SPDX-License-Identifier: MIT

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract YourToken is ERC20 {
    constructor() ERC20("YourToken", "YTK") {
        // Mint 1000 tokens to the deployer (msg.sender)
        // Multiply by 10^18 because ERC20 tokens have 18 decimals by default
        _mint(msg.sender, 1000 * 10 ** 18);
    }
}

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title TestEURC - Euro Coin test token for Arc Testnet DEX
contract TestEURC is ERC20 {
    constructor() ERC20("Euro Coin", "EURC") {
        _mint(msg.sender, 10000000 * 10 ** decimals());
    }

    function decimals() public pure override returns (uint8) {
        return 6;
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

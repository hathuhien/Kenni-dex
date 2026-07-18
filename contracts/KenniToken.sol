// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

/**
 * @title KenniToken
 * @notice Official utility token of the Kenniswap DEX on Arc Testnet.
 * @dev Self-contained ERC20 implementation with a public faucet-style mint
 *      so anyone can claim test KENNI and trade it on Kenniswap.
 */
contract KenniToken {
    string public constant name = "Kenniswap Token";
    string public constant symbol = "KENNI";
    uint8 public constant decimals = 18;

    uint256 public totalSupply;
    address public owner;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event Mint(address indexed to, uint256 value);

    constructor() {
        owner = msg.sender;
        // Initial supply minted to deployer (10,000,000 KENNI)
        _mint(msg.sender, 10_000_000 * 10 ** 18);
    }

    function transfer(address to, uint256 value) external returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    function approve(address spender, uint256 value) external returns (bool) {
        allowance[msg.sender][spender] = value;
        emit Approval(msg.sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) external returns (bool) {
        uint256 allowed = allowance[from][msg.sender];
        require(allowed >= value, "KENNI: insufficient allowance");
        if (allowed != type(uint256).max) {
            allowance[from][msg.sender] = allowed - value;
        }
        _transfer(from, to, value);
        return true;
    }

    /**
     * @notice Public mint (test faucet). Anyone can mint KENNI to trade on Kenniswap.
     * @param to Recipient of the newly minted tokens.
     * @param amount Amount to mint (in wei, 18 decimals).
     */
    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }

    function _transfer(address from, address to, uint256 value) internal {
        require(to != address(0), "KENNI: transfer to zero address");
        uint256 bal = balanceOf[from];
        require(bal >= value, "KENNI: insufficient balance");
        unchecked {
            balanceOf[from] = bal - value;
            balanceOf[to] += value;
        }
        emit Transfer(from, to, value);
    }

    function _mint(address to, uint256 amount) internal {
        require(to != address(0), "KENNI: mint to zero address");
        totalSupply += amount;
        unchecked {
            balanceOf[to] += amount;
        }
        emit Transfer(address(0), to, amount);
        emit Mint(to, amount);
    }
}

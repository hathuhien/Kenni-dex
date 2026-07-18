// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

interface IMintableToken {
    function mint(address to, uint256 amount) external;
    function decimals() external view returns (uint8);
}

/// @title FixedRateSwap - Fixed-rate token swap for Arc Testnet
/// @notice Swaps tokens at fixed USD-based rates. Mints output tokens on demand.
/// @dev USDC (system contract) cannot be minted, so it must be pre-funded.
contract FixedRateSwap {
    address public owner;
    
    // Token address => USD price (scaled by 1e18)
    // e.g. USDC = 1e18, WETH = 2000e18, WBTC = 50000e18
    mapping(address => uint256) public tokenPriceUSD;
    
    // Token address => decimals
    mapping(address => uint8) public tokenDecimals;
    
    // System USDC cannot be minted
    address public immutable systemUSDC;
    
    event Swap(
        address indexed user,
        address indexed tokenIn,
        address indexed tokenOut,
        uint256 amountIn,
        uint256 amountOut
    );
    
    modifier onlyOwner() {
        require(msg.sender == owner, "NOT_OWNER");
        _;
    }
    
    constructor(address _systemUSDC) {
        owner = msg.sender;
        systemUSDC = _systemUSDC;
    }
    
    /// @notice Set price for a token in USD (scaled by 1e18)
    function setTokenPrice(address token, uint256 priceUSD, uint8 decimals_) external onlyOwner {
        tokenPriceUSD[token] = priceUSD;
        tokenDecimals[token] = decimals_;
    }
    
    /// @notice Calculate output amount for a given input
    function getAmountOut(
        address tokenIn,
        address tokenOut,
        uint256 amountIn
    ) public view returns (uint256 amountOut) {
        uint256 priceIn = tokenPriceUSD[tokenIn];
        uint256 priceOut = tokenPriceUSD[tokenOut];
        require(priceIn > 0 && priceOut > 0, "TOKEN_NOT_SUPPORTED");
        
        uint8 decIn = tokenDecimals[tokenIn];
        uint8 decOut = tokenDecimals[tokenOut];
        
        // USD value = amountIn * priceIn / 10^decIn
        // amountOut = USD value * 10^decOut / priceOut
        // Combined: amountOut = amountIn * priceIn * 10^decOut / (priceOut * 10^decIn)
        amountOut = (amountIn * priceIn * (10 ** decOut)) / (priceOut * (10 ** decIn));
    }
    
    /// @notice Swap tokenIn for tokenOut at fixed rate
    function swap(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 minAmountOut,
        address to,
        uint256 deadline
    ) external returns (uint256 amountOut) {
        require(block.timestamp <= deadline, "EXPIRED");
        require(tokenIn != tokenOut, "SAME_TOKEN");
        
        amountOut = getAmountOut(tokenIn, tokenOut, amountIn);
        require(amountOut >= minAmountOut, "INSUFFICIENT_OUTPUT");
        require(amountOut > 0, "ZERO_OUTPUT");
        
        // Take input tokens from user
        IERC20(tokenIn).transferFrom(msg.sender, address(this), amountIn);
        
        // Send output tokens
        if (tokenOut == systemUSDC) {
            // USDC cannot be minted, send from contract balance
            require(IERC20(tokenOut).balanceOf(address(this)) >= amountOut, "INSUFFICIENT_USDC_BALANCE");
            IERC20(tokenOut).transfer(to, amountOut);
        } else {
            // Mint output tokens directly to user
            IMintableToken(tokenOut).mint(to, amountOut);
        }
        
        emit Swap(msg.sender, tokenIn, tokenOut, amountIn, amountOut);
    }
    
    /// @notice Owner can withdraw tokens
    function withdraw(address token, uint256 amount) external onlyOwner {
        IERC20(token).transfer(owner, amount);
    }
    
    /// @notice Allow contract to receive native USDC
    receive() external payable {}
}

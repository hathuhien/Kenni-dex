// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

interface IERC20 {
    function transfer(address to, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

interface IMintable {
    function mint(address to, uint256 amount) external;
}

/// @title KenniSwapV2 - Fixed-rate swap engine for Kenniswap on Arc Testnet
/// @notice Swaps supported tokens at fixed USD-based rates. Real on-chain transfers.
/// @dev Output tokens are paid from the contract's own balance when available;
///      if the balance is insufficient and the token is mintable (e.g. KENNI),
///      the contract mints the shortfall. This supports both official Circle
///      tokens (USDC/EURC/USYC, balance-funded) and the native KENNI token (mintable).
contract KenniSwapV2 {
    address public owner;

    mapping(address => uint256) public tokenPriceUSD; // price scaled by 1e18
    mapping(address => uint8) public tokenDecimals;
    mapping(address => bool) public mintable; // true for KENNI-style tokens

    event Swap(
        address indexed user,
        address indexed tokenIn,
        address indexed tokenOut,
        uint256 amountIn,
        uint256 amountOut
    );
    event PriceSet(address indexed token, uint256 priceUSD, uint8 decimals, bool mintable);

    modifier onlyOwner() {
        require(msg.sender == owner, "NOT_OWNER");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    function setTokenPrice(address token, uint256 priceUSD, uint8 decimals_, bool mintable_) external onlyOwner {
        tokenPriceUSD[token] = priceUSD;
        tokenDecimals[token] = decimals_;
        mintable[token] = mintable_;
        emit PriceSet(token, priceUSD, decimals_, mintable_);
    }

    function getAmountOut(address tokenIn, address tokenOut, uint256 amountIn) public view returns (uint256 amountOut) {
        uint256 priceIn = tokenPriceUSD[tokenIn];
        uint256 priceOut = tokenPriceUSD[tokenOut];
        require(priceIn > 0 && priceOut > 0, "TOKEN_NOT_SUPPORTED");
        uint8 decIn = tokenDecimals[tokenIn];
        uint8 decOut = tokenDecimals[tokenOut];
        amountOut = (amountIn * priceIn * (10 ** decOut)) / (priceOut * (10 ** decIn));
    }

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

        // Pull input tokens from the user
        require(IERC20(tokenIn).transferFrom(msg.sender, address(this), amountIn), "TRANSFER_IN_FAILED");

        // Pay output: prefer existing balance, else mint if allowed
        uint256 bal = IERC20(tokenOut).balanceOf(address(this));
        if (bal >= amountOut) {
            require(IERC20(tokenOut).transfer(to, amountOut), "TRANSFER_OUT_FAILED");
        } else {
            require(mintable[tokenOut], "INSUFFICIENT_LIQUIDITY");
            IMintable(tokenOut).mint(to, amountOut);
        }

        emit Swap(msg.sender, tokenIn, tokenOut, amountIn, amountOut);
    }

    function withdraw(address token, uint256 amount) external onlyOwner {
        require(IERC20(token).transfer(owner, amount), "WITHDRAW_FAILED");
    }

    receive() external payable {}
}

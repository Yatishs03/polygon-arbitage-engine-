// SPDX-License-Identifier: MIT
pragma solidity ^0.8.10;

import "@aave/core-v3/contracts/flashloan/base/FlashLoanSimpleReceiverBase.sol";
import "@aave/core-v3/contracts/interfaces/IPoolAddressesProvider.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@uniswap/v3-periphery/contracts/interfaces/ISwapRouter.sol";

contract FlashArbEngine is FlashLoanSimpleReceiverBase {
    ISwapRouter public immutable swapRouter;
    address public owner;

    // Events
    event ProfitCaptured(uint256 amount, address token);
    event ArbitrageExecuted(address token, uint256 profit);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not authorized");
        _;
    }

    constructor(address _addressProvider, address _swapRouter)
        FlashLoanSimpleReceiverBase(IPoolAddressesProvider(_addressProvider))
    {
        swapRouter = ISwapRouter(_swapRouter);
        owner = msg.sender;
    }

    /**
     * @dev Called by Aave after sending the flashloan.
     */
    function executeOperation(
        address asset,
        uint256 amount,
        uint256 premium,
        address initiator,
        bytes calldata params
    ) external override returns (bool) {
        // Decode params: path for trade + minAmountOut
        (address[] memory path, uint256 minAmountOut) = abi.decode(params, (address[], uint256));

        // Perform trade
        uint256 amountReceived = _executeTrade(asset, amount, path, minAmountOut);

        // Calculate debt
        uint256 totalDebt = amount + premium;

        // Safety check
        require(amountReceived >= totalDebt, "Arb failed: Not enough to repay loan");

        // Repay Aave
        IERC20(asset).approve(address(POOL), totalDebt);

        // Calculate profit
        uint256 profit = amountReceived - totalDebt;

        // Transfer profit to owner
        if (profit > 0) {
            IERC20(asset).transfer(owner, profit);
            emit ProfitCaptured(profit, asset);
            emit ArbitrageExecuted(asset, profit);
        }

        return true;
    }

    /**
     * @dev Executes a swap on Uniswap V3 using the provided path.
     */
    function _executeTrade(
        address asset,
        uint256 amount,
        address[] memory path,
        uint256 minAmountOut
    ) internal returns (uint256) {
        // Approve router to spend tokens
        IERC20(asset).approve(address(swapRouter), amount);

        // Build swap parameters
        ISwapRouter.ExactInputParams memory params = ISwapRouter.ExactInputParams({
            path: abi.encodePacked(path[0], uint24(3000), path[1]), // fee tier 0.3%
            recipient: address(this),
            deadline: block.timestamp,
            amountIn: amount,
            amountOutMinimum: minAmountOut // slippage protection
        });

        // Execute swap
        uint256 amountOut = swapRouter.exactInput(params);
        return amountOut;
    }

    /**
     * @dev Trigger the flashloan from your bot.
     */
    function requestFlashLoan(address _token, uint256 _amount, bytes calldata _params) external onlyOwner {
        POOL.flashLoanSimple(
            address(this),
            _token,
            _amount,
            _params,
            0 // referralCode
        );
    }

    /**
     * @dev Withdraw stuck funds.
     */
    function withdrawToken(address _token) external onlyOwner {
        uint256 balance = IERC20(_token).balanceOf(address(this));
        IERC20(_token).transfer(owner, balance);
    }
}
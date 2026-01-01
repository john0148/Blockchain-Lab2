// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./MyUSD.sol";
import "./Oracle.sol";
import "./MyUSDStaking.sol";

error Engine__InvalidAmount();
error Engine__UnsafePositionRatio();
error Engine__NotLiquidatable();
error Engine__InvalidBorrowRate();
error Engine__NotRateController();
error Engine__InsufficientCollateral();
error Engine__TransferFailed();

contract MyUSDEngine is Ownable {
    uint256 private constant COLLATERAL_RATIO = 150; // 150% collateralization required
    uint256 private constant LIQUIDATOR_REWARD = 10; // 10% reward for liquidators
    uint256 private constant SECONDS_PER_YEAR = 365 days;
    uint256 private constant PRECISION = 1e18;

    MyUSD private i_myUSD;
    Oracle private i_oracle;
    MyUSDStaking private i_staking;
    address private i_rateController;

    uint256 public borrowRate; // Annual interest rate for borrowers in basis points (1% = 100)

    // Total debt shares in the pool
    uint256 public totalDebtShares;

    // Exchange rate between debt shares and MyUSD (1e18 precision)
    uint256 public debtExchangeRate;
    uint256 public lastUpdateTime;

    mapping(address => uint256) public s_userCollateral;
    mapping(address => uint256) public s_userDebtShares;

    event CollateralAdded(address indexed user, uint256 indexed amount, uint256 price);
    event CollateralWithdrawn(address indexed withdrawer, uint256 indexed amount, uint256 price);
    event BorrowRateUpdated(uint256 newRate);
    event DebtSharesMinted(address indexed user, uint256 amount, uint256 shares);
    event DebtSharesBurned(address indexed user, uint256 amount, uint256 shares);
    event Liquidation(
        address indexed user,
        address indexed liquidator,
        uint256 amountForLiquidator,
        uint256 liquidatedUserDebt,
        uint256 price
    );

    modifier onlyRateController() {
        if (msg.sender != i_rateController) revert Engine__NotRateController();
        _;
    }

    constructor(
        address _oracle,
        address _myUSDAddress,
        address _stakingAddress,
        address _rateController
    ) Ownable(msg.sender) {
        i_oracle = Oracle(_oracle);
        i_myUSD = MyUSD(_myUSDAddress);
        i_staking = MyUSDStaking(_stakingAddress);
        i_rateController = _rateController;
        lastUpdateTime = block.timestamp;
        debtExchangeRate = PRECISION; // 1:1 initially
    }

    // ============================================================
    // Checkpoint 2: Depositing Collateral & Understanding Value
    // ============================================================

    /**
     * @notice Allows users to deposit ETH as collateral
     * @dev Receives ETH via msg.value and updates the user's collateral balance
     */
    function addCollateral() public payable {
        // Revert if no ETH is sent
        if (msg.value == 0) revert Engine__InvalidAmount();
        
        // Update user's collateral balance
        s_userCollateral[msg.sender] += msg.value;
        
        // Emit event with current ETH price in MyUSD
        emit CollateralAdded(msg.sender, msg.value, i_oracle.getETHMyUSDPrice());
    }

    /**
     * @notice Calculates the USD value of a user's ETH collateral
     * @param user The address of the user
     * @return The USD value of the user's collateral (with 1e18 precision)
     */
    function calculateCollateralValue(address user) public view returns (uint256) {
        uint256 collateralAmount = s_userCollateral[user];
        // Get ETH price in MyUSD from oracle (already has 1e18 precision)
        // collateralAmount is in wei (1e18 wei = 1 ETH)
        // Result: (wei * price) / PRECISION = USD value
        return (collateralAmount * i_oracle.getETHMyUSDPrice()) / PRECISION;
    }

    // ============================================================
    // Checkpoint 3: Interest Calculation System
    // ============================================================

    /**
     * @notice Calculates what the exchange rate would be if interest were accrued right now
     * @return The current exchange rate including accrued interest
     * @dev Uses share-based system: as interest accrues, each share becomes worth more MyUSD
     */
    function _getCurrentExchangeRate() internal view returns (uint256) {
        // If no debt exists, return current rate
        if (totalDebtShares == 0) return debtExchangeRate;
        
        // Calculate time elapsed since last update
        uint256 timeElapsed = block.timestamp - lastUpdateTime;
        if (timeElapsed == 0 || borrowRate == 0) return debtExchangeRate;
        
        // Calculate total debt value (shares * exchange rate)
        uint256 totalDebtValue = (totalDebtShares * debtExchangeRate) / PRECISION;
        
        // Calculate interest: (totalDebt * rate * time) / (seconds per year * 100%)
        // borrowRate is in basis points, so divide by 10000 (100.00%)
        uint256 interest = (totalDebtValue * borrowRate * timeElapsed) / (SECONDS_PER_YEAR * 10000);
        
        // Return new exchange rate: current rate + (interest in shares)
        // Convert interest to per-share value: (interest * PRECISION) / totalShares
        return debtExchangeRate + (interest * PRECISION) / totalDebtShares;
    }

    /**
     * @notice Updates the debt exchange rate to include accrued interest
     * @dev Called before any operation that changes debt
     */
    function _accrueInterest() internal {
        // If no debt, just update timestamp
        if (totalDebtShares == 0) {
            lastUpdateTime = block.timestamp;
            return;
        }
        
        // Update exchange rate with accrued interest
        debtExchangeRate = _getCurrentExchangeRate();
        lastUpdateTime = block.timestamp;
    }

    /**
     * @notice Converts a MyUSD amount to the equivalent number of debt shares
     * @param amount The amount of MyUSD to convert
     * @return The number of shares equivalent to the given MyUSD amount
     * @dev Like currency conversion: if 1 share = 1.1 MyUSD, then 100 MyUSD = 100/1.1 shares
     */
    function _getMyUSDToShares(uint256 amount) internal view returns (uint256) {
        uint256 currentExchangeRate = _getCurrentExchangeRate();
        // Convert: (amount * PRECISION) / exchangeRate
        return (amount * PRECISION) / currentExchangeRate;
    }

    // ============================================================
    // Checkpoint 4: Minting MyUSD & Position Health
    // ============================================================

    /**
     * @notice Calculates a user's current debt including accrued interest
     * @param user The address of the user
     * @return The total MyUSD debt value including interest
     * @dev Converts shares to MyUSD value using current exchange rate
     */
    function getCurrentDebtValue(address user) public view returns (uint256) {
        // If user has no debt shares, return 0
        if (s_userDebtShares[user] == 0) return 0;
        
        // Get current exchange rate (includes accrued interest)
        uint256 currentExchangeRate = _getCurrentExchangeRate();
        
        // Calculate debt value: (shares * exchangeRate) / PRECISION
        return (s_userDebtShares[user] * currentExchangeRate) / PRECISION;
    }

    /**
     * @notice Calculates a user's collateralization ratio
     * @param user The address of the user
     * @return The collateralization ratio (with 1e18 precision)
     * @dev Ratio = (collateral value / debt value). Higher is safer.
     */
    function calculatePositionRatio(address user) public view returns (uint256) {
        uint256 debtValue = getCurrentDebtValue(user);
        
        // If no debt, position is infinitely safe
        if (debtValue == 0) return type(uint256).max;
        
        uint256 collateralValue = calculateCollateralValue(user);
        
        // Calculate ratio: (collateralValue * PRECISION) / debtValue
        return (collateralValue * PRECISION) / debtValue;
    }

    /**
     * @notice Validates that a user's position meets the minimum collateralization ratio
     * @param user The address of the user
     * @dev Reverts if position ratio is below 150%
     */
    function _validatePosition(address user) internal view {
        uint256 positionRatio = calculatePositionRatio(user);
        
        // Check if ratio meets minimum requirement
        // positionRatio is in PRECISION (1e18), so multiply by 100
        // COLLATERAL_RATIO is 150 (representing 150%)
        if ((positionRatio * 100) < COLLATERAL_RATIO * PRECISION) {
            revert Engine__UnsafePositionRatio();
        }
    }

    /**
     * @notice Allows users to mint MyUSD against their collateral
     * @param mintAmount The amount of MyUSD to mint
     * @dev Position must remain above 150% collateralized after minting
     */
    function mintMyUSD(uint256 mintAmount) public {
        // Check for zero amount
        if (mintAmount == 0) revert Engine__InvalidAmount();
        
        // Convert MyUSD amount to shares
        uint256 shares = _getMyUSDToShares(mintAmount);
        
        // Update user's debt shares
        s_userDebtShares[msg.sender] += shares;
        
        // Update total debt shares
        totalDebtShares += shares;
        
        // Validate position is still safe (will revert if not)
        _validatePosition(msg.sender);
        
        // Mint MyUSD tokens to user
        i_myUSD.mintTo(msg.sender, mintAmount);
        
        // Emit event
        emit DebtSharesMinted(msg.sender, mintAmount, shares);
    }

    // ============================================================
    // Checkpoint 5: Accruing Interest & Managing Borrow Rates
    // ============================================================

    /**
     * @notice Allows the rate controller to update the borrow rate
     * @param newRate The new annual borrow rate in basis points (1% = 100)
     * @dev Must be >= savings rate to ensure system sustainability
     */
    function setBorrowRate(uint256 newRate) external onlyRateController {
        // Ensure borrow rate covers savings rate
        if (newRate < i_staking.savingsRate()) revert Engine__InvalidBorrowRate();
        
        // Accrue interest at old rate before changing
        _accrueInterest();
        
        // Update rate
        borrowRate = newRate;
        
        // Emit event
        emit BorrowRateUpdated(newRate);
    }

    // ============================================================
    // Checkpoint 6: Repaying Debt & Withdrawing Collateral
    // ============================================================

    /**
     * @notice Allows users to repay up to a specified amount of their debt
     * @param amount The maximum amount of MyUSD to repay
     * @dev If amount > debt, only the actual debt is repaid (prevents dust from interest accrual)
     */
    function repayUpTo(uint256 amount) public {
        // Convert amount to shares
        uint256 amountInShares = _getMyUSDToShares(amount);
        
        // Check if user is trying to repay more than they owe
        if (amountInShares > s_userDebtShares[msg.sender]) {
            // Cap at user's actual debt
            amountInShares = s_userDebtShares[msg.sender];
            amount = getCurrentDebtValue(msg.sender);
        }

        // Check for zero amount or insufficient balance
        if (amount == 0 || i_myUSD.balanceOf(msg.sender) < amount) {
            revert MyUSD__InsufficientBalance();
        }

        // Check allowance
        if (i_myUSD.allowance(msg.sender, address(this)) < amount) {
            revert MyUSD__InsufficientAllowance();
        }

        // Update user's debt shares
        s_userDebtShares[msg.sender] -= amountInShares;
        
        // Update total debt shares
        totalDebtShares -= amountInShares;

        // Burn MyUSD from user
        i_myUSD.burnFrom(msg.sender, amount);

        // Emit event
        emit DebtSharesBurned(msg.sender, amount, amountInShares);
    }

    /**
     * @notice Allows users to withdraw their ETH collateral
     * @param amount The amount of ETH to withdraw (in wei)
     * @dev Position must remain above 150% collateralized after withdrawal (if user has debt)
     */
    function withdrawCollateral(uint256 amount) external {
        // Check for zero amount
        if (amount == 0) revert Engine__InvalidAmount();
        
        // Check if user has enough collateral
        if (s_userCollateral[msg.sender] < amount) revert Engine__InsufficientCollateral();
        
        // Reduce user's collateral
        s_userCollateral[msg.sender] -= amount;

        // Validate position if user has debt
        if (s_userDebtShares[msg.sender] > 0) {
            _validatePosition(msg.sender);
        }

        // Transfer ETH to user
        (bool sent, ) = payable(msg.sender).call{value: amount}("");
        if (!sent) revert Engine__TransferFailed();

        // Emit event with current price
        emit CollateralWithdrawn(msg.sender, amount, i_oracle.getETHMyUSDPrice());
    }

    // ============================================================
    // Checkpoint 7: Liquidation - Enforcing System Stability
    // ============================================================

    /**
     * @notice Checks if a user's position can be liquidated
     * @param user The address of the user to check
     * @return true if the position is below 150% collateralized, false otherwise
     * @dev A liquidatable position threatens system solvency
     */
    function isLiquidatable(address user) public view returns (bool) {
        uint256 positionRatio = calculatePositionRatio(user);
        
        // Position is liquidatable if ratio < 150%
        return (positionRatio * 100) < COLLATERAL_RATIO * PRECISION;
    }

    /**
     * @notice Liquidates an unsafe position
     * @param user The address of the user to liquidate
     * @dev Liquidator pays user's debt and receives their collateral + 10% bonus
     * @dev This maintains system health by resolving undercollateralized positions
     */
    function liquidate(address user) external {
        // Check if position is actually liquidatable
        if (!isLiquidatable(user)) {
            revert Engine__NotLiquidatable();
        }

        // Get user's current debt and collateral
        uint256 userDebtValue = getCurrentDebtValue(user);
        uint256 userCollateral = s_userCollateral[user];
        uint256 collateralValue = calculateCollateralValue(user);

        // Check liquidator has enough MyUSD to pay debt
        if (i_myUSD.balanceOf(msg.sender) < userDebtValue) {
            revert MyUSD__InsufficientBalance();
        }

        // Check liquidator has approved engine to spend MyUSD
        if (i_myUSD.allowance(msg.sender, address(this)) < userDebtValue) {
            revert MyUSD__InsufficientAllowance();
        }

        // Burn liquidator's MyUSD to pay off debt
        i_myUSD.burnFrom(msg.sender, userDebtValue);

        // Clear user's debt
        totalDebtShares -= s_userDebtShares[user];
        s_userDebtShares[user] = 0;

        // Calculate collateral for liquidator
        // 1. Amount of collateral that covers the debt
        uint256 collateralToCoverDebt = (userDebtValue * userCollateral) / collateralValue;
        
        // 2. Add 10% liquidation bonus
        uint256 rewardAmount = (collateralToCoverDebt * LIQUIDATOR_REWARD) / 100;
        uint256 amountForLiquidator = collateralToCoverDebt + rewardAmount;
        
        // 3. Cap at user's total collateral (edge case for severe undercollateralization)
        if (amountForLiquidator > userCollateral) {
            amountForLiquidator = userCollateral;
        }

        // Update user's remaining collateral
        s_userCollateral[user] = userCollateral - amountForLiquidator;

        // Transfer collateral to liquidator
        (bool sent, ) = payable(msg.sender).call{value: amountForLiquidator}("");
        if (!sent) revert Engine__TransferFailed();

        // Emit liquidation event
        emit Liquidation(user, msg.sender, amountForLiquidator, userDebtValue, i_oracle.getETHMyUSDPrice());
    }
}

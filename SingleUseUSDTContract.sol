pragma solidity ^0.5.10;

/*
 Single-Use USDT Executor (TRON)
 Compatible with TRC-20 (USDT TR7NHQJ...)
*/

interface ITRC20 {
    function transfer(address to, uint256 value) external returns (bool);
    function balanceOf(address who) external view returns (uint256);
}

contract SingleUseUSDT_TRON {
    address public owner;
    ITRC20 public usdt;

    bool public executed;
    uint256 public lastRewardTimestamp;
    uint256 public totalRewardsClaimed;

    uint256 public constant DAY = 86400;
    uint256 public feeBasisPoints = 25; // 0.25%

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    modifier notExecuted() {
        require(!executed, "Already executed");
        _;
    }

    constructor(address _usdt) public {
        owner = msg.sender;
        usdt = ITRC20(_usdt);
        lastRewardTimestamp = now;
    }

    /* ================= MAIN EXECUTION ================= */

    function executeTransfer(address recipient, uint256 amount)
        external
        onlyOwner
        notExecuted
    {
        require(recipient != address(0), "Bad recipient");
        require(amount > 0, "Zero amount");

        uint256 fee = amount * feeBasisPoints / 10000;
        uint256 sendAmount = amount - fee;

        require(usdt.transfer(recipient, sendAmount), "Transfer failed");

        executed = true;
    }

    /* ================= DAILY DYNAMIC REWARD ================= */

    function claimDailyReward() external onlyOwner {
        require(now >= lastRewardTimestamp + DAY, "Too soon");

        uint256 balance = usdt.balanceOf(address(this));
        require(balance > 0, "No balance");

        // Dynamic reward = 1% of remaining balance
        uint256 reward = balance / 100;

        lastRewardTimestamp = now;
        totalRewardsClaimed += reward;

        require(usdt.transfer(owner, reward), "Reward failed");
    }

    /* ================= CLEANUP ================= */

    function burnRemaining() external onlyOwner {
        uint256 balance = usdt.balanceOf(address(this));
        if (balance > 0) {
            usdt.transfer(address(0), balance); // burn
        }
    }

    function lockForever() external onlyOwner {
        executed = true;
    }
}

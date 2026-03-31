// SPDX-License-Identifier: LGPL-3.0-only

pragma solidity 0.8.24;

import "./interfaces/IRewardToken.sol";

/// @title TokenBank
/// @author Alvaro Dapena
/// @notice Simple token bank that allows users to deposit and withdraw Ether and RewardToken balances.
/// @dev The bank tracks internal balances per user and can whitelist token depositors for reward claims.
contract TokenBank {

    /// @notice Maximum Ether balance each user can hold in the bank.
    uint256 public maxEthBalance;
    /// @notice Maximum RewardToken balance each user can hold in the bank.
    uint256 public maxTokenBalance;
    /// @notice Address allowed to update administrative bank parameters.
    address public admin;
    /// @notice Internal Ether balance tracked for each user.
    mapping(address => uint256) public userEthBalance; // ETH user balance
    /// @notice Internal RewardToken balance tracked for each user.
    mapping(address => uint256) public userTokenBalance; // TokenRewardBalance

    /// @notice Reward token handled by the bank.
    IRewardToken public token;

    /// @notice Emitted when a user deposits Ether into the bank.
    /// @param user_ Address that deposited Ether.
    /// @param etheramount_ Amount of Ether deposited.
    event EtherDeposit(address user_, uint256 etheramount_);
    /// @notice Emitted when a user withdraws Ether from the bank.
    /// @param user_ Address that withdrew Ether.
    /// @param etheramount_ Amount of Ether withdrawn.
    event EtherWithdraw(address user_, uint256 etheramount_);
    /// @notice Emitted when a user deposits RewardToken into the bank.
    /// @param user_ Address that deposited tokens.
    /// @param tokenamount_ Net amount of tokens credited to the user.
    event TokenDeposit(address user_, uint256 tokenamount_);
    /// @notice Emitted when a user withdraws RewardToken from the bank.
    /// @param user_ Address that withdrew tokens.
    /// @param tokenamount_ Amount of tokens withdrawn.
    event TokenWithdraw(address user_, uint256 tokenamount_);

    /// @notice Restricts a function so only the admin can call it.
    modifier onlyAdmin() {
        require(msg.sender == admin, "You are not allowed");
        _;
    }

    /// @notice Deploys the token bank with its operating limits and linked reward token.
    /// @param maxEthBalance_ Maximum Ether balance allowed per user.
    /// @param maxTokenBalance_ Maximum token balance allowed per user.
    /// @param admin_ Address assigned as admin.
    /// @param token_ Address of the reward token contract.
    constructor(uint256 maxEthBalance_, uint256 maxTokenBalance_, address admin_, address token_) {
        maxEthBalance = maxEthBalance_;
        maxTokenBalance = maxTokenBalance_;
        admin = admin_;
        token = IRewardToken(token_);
    }

    /// @notice Deposits Ether into the bank and credits the sender's internal balance.
    /// @dev Reverts if the deposit would exceed the configured per-user Ether limit.
    function depositEther() external payable{
        require(userEthBalance[msg.sender] + msg.value <= maxEthBalance, "MaxBalance reached");
        userEthBalance[msg.sender] += msg.value;

        emit EtherDeposit(msg.sender, msg.value);
    }

    /// @notice Withdraws Ether from the sender's internal bank balance.
    /// @dev Follows the checks-effects-interactions pattern before transferring Ether.
    /// @param amount_ Amount of Ether to withdraw.
    function withdrawEther(uint256 amount_) external {
        require(amount_ <= userEthBalance[msg.sender], "Not enough ether");
                                                                            // CEI pattern: 1. Checks   2. Effects  3. Interaction
                                                                            // Reentrancy attacks

        // 1. Update state
        userEthBalance[msg.sender] -= amount_;

        // 2. Transfer ether
        (bool success, )= msg.sender.call{value: amount_}(""); // RECEIVE
        require(success, "Transfer failed");

        emit EtherWithdraw(msg.sender, amount_);
    }

    /// @notice Deposits RewardToken into the bank and credits the net received amount.
    /// @dev The credited amount is calculated from the bank balance delta to support fee-on-transfer tokens.
    /// The depositor is also added to the token whitelist for reward eligibility.
    /// @param amount_ Requested token amount to transfer into the bank.
    function depositRewardToken(uint256 amount_) external{
        require(amount_ > 0, "Not enough amount to deposit");
        
        uint256 beforeBalance = token.balanceOf(address(this));

        token.transferFrom(msg.sender, address(this), amount_);

        uint256 afterBalance = token.balanceOf(address(this));
        uint256 received = afterBalance - beforeBalance;

        require(userTokenBalance[msg.sender] + received <= maxTokenBalance, "Max token balance reached");
        userTokenBalance[msg.sender] += received;

        token.addToWhitelist(msg.sender);

        emit TokenDeposit(msg.sender, received);
    }


    /// @notice Withdraws RewardToken from the sender's internal bank balance.
    /// @param amount_ Amount of tokens to withdraw.
    function withdrawRewardToken(uint256 amount_) external {
        require(amount_ <= userTokenBalance[msg.sender], "Not enough RewardToken");
        userTokenBalance[msg.sender] -= amount_;

        token.transfer(msg.sender, amount_);

        emit TokenWithdraw(msg.sender, amount_);
    }

    /// @notice Updates the maximum Ether and token balances allowed per user.
    /// @dev Only callable by the admin.
    /// @param newMaxEthBalance_ New per-user Ether balance limit.
    /// @param newMaxTokenBalance_ New per-user token balance limit.
    function modifyMaxBalance(uint256 newMaxEthBalance_, uint newMaxTokenBalance_) external onlyAdmin{
        maxEthBalance = newMaxEthBalance_;
        maxTokenBalance = newMaxTokenBalance_;
    }
}

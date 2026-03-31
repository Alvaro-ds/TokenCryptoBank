// SPDX-License-Identifier: LGPL-3.0-only

pragma solidity 0.8.24;

import "./interfaces/IRewardToken.sol";

contract TokenBank {

    // Variables
    uint256 public maxEthBalance;
    uint256 public maxTokenBalance;
    address public admin;
    mapping(address => uint256) public userEthBalance; // ETH user balance
    mapping(address => uint256) public userTokenBalance; // TokenRewardBalance

    IRewardToken public token;

    // Events
    event EtherDeposit(address user_, uint256 etheramount_);
    event EtherWithdraw(address user_, uint256 etheramount_);
    event TokenDeposit(address user_, uint256 tokenamount_);
    event TokenWithdraw(address user_, uint256 tokenamount_);

    // Modifiers
    modifier onlyAdmin() {
        require(msg.sender == admin, "You are not allowed");
        _;
    }

    constructor(uint256 maxEthBalance_, uint256 maxTokenBalance_, address admin_, address token_) {
        maxEthBalance = maxEthBalance_;
        maxTokenBalance = maxTokenBalance_;
        admin = admin_;
        token = IRewardToken(token_);
    }

    // External Functions

    // 1. Deposit Ether
    function depositEther() external payable{
        require(userEthBalance[msg.sender] + msg.value <= maxEthBalance, "MaxBalance reached");
        userEthBalance[msg.sender] += msg.value;

        emit EtherDeposit(msg.sender, msg.value);
    }

    // 2. Withdraw Ether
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

    // 3. Deposit RewardToken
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


    // 4. Withdraw RewardToken
    function withdrawRewardToken(uint256 amount_) external {
        require(amount_ <= userTokenBalance[msg.sender], "Not enough RewardToken");
        userTokenBalance[msg.sender] -= amount_;

        token.transfer(msg.sender, amount_);

        emit TokenWithdraw(msg.sender, amount_);
    }

    // 5. Modify maxBalance
    function modifyMaxBalance(uint256 newMaxEthBalance_, uint newMaxTokenBalance_) external onlyAdmin{
        maxEthBalance = newMaxEthBalance_;
        maxTokenBalance = newMaxTokenBalance_;
    }
}
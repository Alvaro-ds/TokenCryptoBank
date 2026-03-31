// SPDX-License-Identifier: LGPL-3.0-only

pragma solidity 0.8.24;
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title RewardToken
/// @author Alvaro Dapena
/// @notice ERC20 token with transfer fees, a whitelist-based reward claim mechanism,
/// and configurable reward distribution settings.
/// @dev Transfer fees are accumulated in the token contract itself and later used as a reward pool.
contract RewardToken is ERC20{

    /// @notice Address with permission to manage whitelist, fees, rewards, and ownership.
    address public owner;
    /// @notice Fee percentage charged on regular token transfers.
    /// @dev Applied only when both `from` and `to` are non-zero addresses.
    uint256 public feePercent = 2;
    /// @notice Fixed amount distributed to each eligible user when claiming rewards.
    uint256 public rewardAmount;

    /// @notice Tracks which addresses are eligible to claim rewards.
    mapping(address => bool) public whiteListed;
    /// @notice Tracks whether an address has already claimed its reward.
    mapping(address => bool) public claimed;

    /// @notice Deploys the reward token and mints the initial supply to the deployer.
    /// @param name_ ERC20 token name.
    /// @param symbol_ ERC20 token symbol.
    /// @param rewardAmount_ Reward amount assigned to each successful claim.
    constructor(string memory name_, string memory symbol_, uint256 rewardAmount_) ERC20(name_, symbol_){
        owner = msg.sender;
        rewardAmount = rewardAmount_;
        _mint(msg.sender, 1000 * 1e18);
    }


    /// @notice Updates balances during minting, burning, and transfers.
    /// @dev For regular transfers, a fee is retained in the contract and the net amount is sent to the recipient.
    /// Mint and burn operations are forwarded unchanged to the parent implementation.
    /// @param from Address sending tokens.
    /// @param to Address receiving tokens.
    /// @param value Amount being moved.
    function _update(address from, address to, uint256 value) internal override {
        
        if (from != address(0) && to != address(0)) {
            uint256 feeCorresponding = (value * feePercent) / 100;
            uint256 netAmount = value - feeCorresponding;

            super._update(from, address(this), feeCorresponding);

            super._update(from, to, netAmount);
        
        } else {
            super._update(from, to, value);
        }

    }

    /// @notice Grants reward eligibility to a user.
    /// @dev Only callable by the current owner.
    /// @param user_ Address to add to the whitelist.
    function addToWhitelist(address user_) external{

        require(msg.sender == owner, "Not owner");
        whiteListed[user_] = true;
    }

    /// @notice Claims the configured reward from the contract-held fee pool.
    /// @dev Uses a pull-payment style flow where eligible users claim rewards themselves.
    /// Reverts if the caller is not whitelisted, has already claimed, or the pool is underfunded.
    function claim() external {

        require(whiteListed[msg.sender], "Not in the white list");
        require(!claimed[msg.sender], "Already claimed");

        require(balanceOf(address(this)) >= rewardAmount, "Insuficient amount at pool");

        claimed[msg.sender] = true;

        super._update(address(this), msg.sender, rewardAmount);
    }

    /// @notice Updates the transfer fee percentage.
    /// @dev Only callable by the current owner. The fee is capped at 10%.
    /// @param newFeePercent_ New fee percentage to apply on transfers.
    function setFee(uint256 newFeePercent_) external {

        require(msg.sender == owner, "Not owner");
        require(newFeePercent_ <= 10, "Too high fee");

        feePercent = newFeePercent_;
    }

    /// @notice Updates the reward amount distributed per claim.
    /// @dev Only callable by the current owner.
    /// @param newRewardAmount_ New reward amount for future claims.
    function setRewardAmount(uint256 newRewardAmount_) external {
        require(msg.sender == owner, "Not owner");

        rewardAmount = newRewardAmount_;
    }

    /// @notice Transfers contract ownership to a new address.
    /// @dev Only callable by the current owner.
    /// @param newOwner_ Address that will become the new owner.
    function transferOwnership(address newOwner_) external {
        require(msg.sender == owner, "Not owner");

        owner = newOwner_;
    }

}

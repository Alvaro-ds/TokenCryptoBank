// SPDX-License-Identifier: LGPL-3.0-only

pragma solidity 0.8.24;

/// @title IRewardToken
/// @author Alvaro Dapena
/// @notice Minimal interface for interacting with the RewardToken contract from the bank.
interface IRewardToken {
    /// @notice Transfers tokens from one address to another using allowance.
    /// @param from Source address.
    /// @param to Destination address.
    /// @param amount Token amount to transfer.
    /// @return True if the transfer succeeds.
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    /// @notice Transfers tokens to another address.
    /// @param to Destination address.
    /// @param amount Token amount to transfer.
    /// @return True if the transfer succeeds.
    function transfer(address to, uint256 amount) external returns (bool);
    /// @notice Returns the token balance of an account.
    /// @param account Account to query.
    /// @return Current token balance.
    function balanceOf(address account) external view returns (uint256);

    /// @notice Adds a user to the reward whitelist.
    /// @param user_ Address to whitelist.
    function addToWhitelist(address user_) external;
}

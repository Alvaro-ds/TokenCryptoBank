// SPDX-License-Identifier: LGPL-3.0-only

pragma solidity 0.8.24;

interface IRewardToken {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);

    function addToWhitelist(address user_) external;
}
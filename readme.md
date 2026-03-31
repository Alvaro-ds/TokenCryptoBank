# TokenBank

This project is a Solidity learning example that combines two previous ideas into a single system:

- a simple multi-user Ether bank
- a custom ERC-20 reward token with fee-based reward accumulation

In this repository, both ideas have been integrated and adapted so the bank can manage Ether deposits and custom token deposits in the same project.

The original concepts come from two previous projects whose contracts are available in other GitHub repositories, but the contracts included here have been modified to work together as a unified version.

## Project Purpose

The goal of this project is educational. It demonstrates how to:

- manage user Ether balances inside a contract
- interact with an external token contract through an interface
- deposit and withdraw ERC-20 tokens
- apply access control with modifiers and ownership checks
- connect multiple smart contracts in a single workflow

## Project Structure

```text
TokenBank/
|- contracts/
|  |- RewardToken.sol
|  `- TokenBank.sol
|- interfaces/
|  `- IRewardToken.sol
|- .gitignore
`- readme.md
```

## Main Components

This project contains:

- [`contracts/TokenBank.sol`](./contracts/TokenBank.sol)
- [`contracts/RewardToken.sol`](./contracts/RewardToken.sol)
- [`interfaces/IRewardToken.sol`](./interfaces/IRewardToken.sol)

## Relation to Previous Projects

This project merges and extends the ideas from two earlier projects:

- `CryptoBank`: the base logic for multi-user Ether deposits and withdrawals
- `RewardToken`: the base logic for a custom ERC-20 token with transfer fees and reward claiming

In this version, those earlier contracts were not copied as-is. They were modified so both systems could interact with each other inside the same project.

Examples of those changes include:

- adding token deposit and withdrawal logic to the bank
- connecting the bank to the token through an interface
- allowing the bank workflow to whitelist users in the reward token system
- adapting ownership and deployment flow so both contracts can be used together

## Solidity Version

All files use:

```solidity
pragma solidity 0.8.24;
```

Use compiler version `0.8.24`.

## Architecture Overview

The project is based on two connected contracts:

- `TokenBank` manages user balances for Ether and reward tokens
- `RewardToken` implements a custom ERC-20 token with fees and claimable rewards

The connection is made through the `IRewardToken` interface, which defines the external token functions that the bank needs to call.

## Contracts

### TokenBank

`TokenBank` stores:

- `maxEthBalance`: maximum Ether balance allowed per user
- `maxTokenBalance`: maximum token balance allowed per user
- `admin`: administrator address
- `userEthBalance`: mapping of user Ether balances
- `userTokenBalance`: mapping of user token balances
- `token`: reference to the deployed reward token contract

Its constructor is:

```solidity
constructor(
    uint256 maxEthBalance_,
    uint256 maxTokenBalance_,
    address admin_,
    address token_
)
```

It includes:

- Ether deposit and withdrawal functions
- reward token deposit and withdrawal functions
- an admin-only function to update both maximum balance limits
- events for Ether and token movements

### RewardToken

`RewardToken` extends OpenZeppelin's `ERC20` implementation.

It stores:

- `owner`: account with administrative permissions
- `feePercent`: transfer fee percentage
- `rewardAmount`: fixed reward amount claimable by approved users
- `whiteListed`: mapping of users allowed to claim rewards
- `claimed`: mapping of users that already claimed

Its main behavior includes:

- charging a fee on normal transfers through `_update(...)`
- accumulating fees in the contract itself
- allowing approved users to claim a token reward
- letting the owner configure fee percentage and reward amount
- allowing ownership transfer to support integration with the bank

## Interface

The `IRewardToken` interface exposes the token functions used by the bank:

```solidity
function transferFrom(address from, address to, uint256 amount) external returns (bool);
function transfer(address to, uint256 amount) external returns (bool);
function balanceOf(address account) external view returns (uint256);
function addToWhitelist(address user_) external;
```

This allows `TokenBank` to interact with the token contract without importing its full implementation.

## Contract Rules

The system is built around these rules:

- it supports multiple users
- users can deposit and withdraw Ether
- users can deposit and withdraw reward tokens
- each user has a maximum Ether balance
- each user has a maximum token balance
- only the admin can modify the balance limits
- only whitelisted users can claim token rewards
- each whitelisted user can claim only once

## Main Functions

### `depositEther()`

```solidity
function depositEther() external payable
```

Behavior:

- accepts Ether from the caller
- updates `userEthBalance[msg.sender]`
- reverts if the user's Ether balance would exceed `maxEthBalance`
- emits `EtherDeposit`

### `withdrawEther(uint256 amount_)`

```solidity
function withdrawEther(uint256 amount_) external
```

Behavior:

- lets a user withdraw previously deposited Ether
- reverts if the requested amount is higher than the stored user balance
- updates state before sending Ether
- uses low-level `call`
- emits `EtherWithdraw`

This function follows the Checks-Effects-Interactions pattern:

1. Check the available balance
2. Update the internal balance
3. Transfer Ether

### `depositRewardToken(uint256 amount_)`

```solidity
function depositRewardToken(uint256 amount_) external
```

Behavior:

- transfers reward tokens from the user to the bank contract
- compares token balances before and after transfer
- stores the real amount received
- reverts if the user's token balance would exceed `maxTokenBalance`
- adds the user to the reward token whitelist
- emits `TokenDeposit`

This balance-difference approach is useful because the token applies a transfer fee.

### `withdrawRewardToken(uint256 amount_)`

```solidity
function withdrawRewardToken(uint256 amount_) external
```

Behavior:

- lets a user withdraw stored reward tokens
- reverts if the requested amount exceeds the tracked balance
- transfers tokens from the bank to the user
- emits `TokenWithdraw`

### `modifyMaxBalance(uint256 newMaxEthBalance_, uint256 newMaxTokenBalance_)`

```solidity
function modifyMaxBalance(uint256 newMaxEthBalance_, uint256 newMaxTokenBalance_) external onlyAdmin
```

Behavior:

- can only be called by the admin
- updates the Ether and token limits

### `claim()`

```solidity
function claim() external
```

Behavior in `RewardToken`:

- allows a whitelisted user to claim the configured reward amount
- reverts if the user is not whitelisted
- reverts if the user already claimed
- reverts if the reward pool does not contain enough tokens

## Events

`TokenBank` emits:

- `EtherDeposit(address user_, uint256 etheramount_)`
- `EtherWithdraw(address user_, uint256 etheramount_)`
- `TokenDeposit(address user_, uint256 tokenamount_)`
- `TokenWithdraw(address user_, uint256 tokenamount_)`

These events help track user activity on-chain.

## How the Flow Works

1. Deploy `RewardToken`.
2. Deploy `TokenBank` with the token address.
3. If needed, transfer token ownership to the bank contract so it can whitelist users through `addToWhitelist(...)`.
4. Users deposit Ether through `depositEther()`.
5. Users approve the bank contract to spend reward tokens.
6. Users deposit tokens through `depositRewardToken(amount_)`.
7. The bank records the real token amount received after transfer fees.
8. Whitelisted users can later call `claim()` on the reward token contract.

## How to Use in Remix

1. Open [Remix IDE](https://remix.ethereum.org/).
2. Create or open a workspace.
3. Add the files from `contracts` and `interfaces`.
4. Install OpenZeppelin dependencies if needed.
5. Open the **Solidity Compiler** tab.
6. Select compiler version `0.8.24`.
7. Compile `RewardToken.sol`, `IRewardToken.sol`, and `TokenBank.sol`.
8. Deploy `RewardToken` first with:
   - `name_`
   - `symbol_`
   - `rewardAmount_`
9. Deploy `TokenBank` with:
   - `maxEthBalance_`
   - `maxTokenBalance_`
   - `admin_`
   - `token_` as the deployed `RewardToken` address
10. If you want the bank to whitelist users automatically, call `transferOwnership(tokenBankAddress)` on `RewardToken`.
11. To test Ether deposits, send Ether to `depositEther()`.
12. To test token deposits, first call `approve(tokenBankAddress, amount_)` on `RewardToken`.
13. Call `depositRewardToken(amount_)` from the user account.
14. Test withdrawals with `withdrawEther(...)` and `withdrawRewardToken(...)`.
15. Call `claim()` from a whitelisted user to test the reward mechanism.

## Example

If:

- `maxEthBalance` is `5 ether`
- `maxTokenBalance` is `1000 tokens`
- a user deposits `2 ether`
- the same user deposits reward tokens
- the token transfer charges a fee

Then:

- the Ether balance is updated normally
- the token balance stored in the bank reflects the amount actually received
- the user may become eligible to claim the configured reward if properly whitelisted

## Important Notes

- This project is for learning purposes only.
- It is a merged and modified version of two previous projects, not a direct copy of them.
- The token uses transfer fees, so the amount sent and the amount received may differ.
- The bank tries to account for this by measuring token balance changes before and after deposit.
- For automatic whitelisting to work, the `TokenBank` contract must have the required permission in `RewardToken`.
- The import path in `TokenBank.sol` may need adjustment depending on how the project is compiled in Remix.
- This is not a production-ready banking or token system.
- A real-world version would require more testing, access-control review, and additional security protections.

## What You Can Learn From This Project

- How to combine two Solidity projects into a single integrated system
- How a contract can manage both Ether and ERC-20 balances
- How interfaces are used for contract-to-contract interaction
- How fee-on-transfer tokens affect accounting logic
- How whitelisting and reward claiming can be connected to a bank workflow
- How ownership and permissions affect inter-contract calls

## License

This project uses the license declared in the source code:

`LGPL-3.0-only`

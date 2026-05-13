// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../IWaveHistory.sol";

/// @dev Test stub — manually set streaks per contributor.
contract MockWaveHistory is IWaveHistory {
    mapping(address => uint32) private _streaks;

    function setStreak(address contributor, uint32 streak) external {
        _streaks[contributor] = streak;
    }

    function getStreak(address contributor) external view override returns (uint32) {
        return _streaks[contributor];
    }
}

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./IWaveHistory.sol";

contract LoyaltyWave {
    IWaveHistory public immutable waveHistory;

    constructor(address _waveHistory) {
        waveHistory = IWaveHistory(_waveHistory);
    }

    /// @notice Returns the loyalty multiplier for a contributor.
    /// @dev 1000 = 1.0x, 1100 = 1.1x, capped at 1500 = 1.5x
    function getLoyaltyMultiplier(address contributor) public view returns (uint256) {
        uint32 consecutiveWaves = waveHistory.getStreak(contributor);
        uint256 multiplier = 1000 + (consecutiveWaves * 100);
        return multiplier > 1500 ? 1500 : multiplier;
    }
}

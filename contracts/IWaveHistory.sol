// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IWaveHistory {
    /// @notice Returns the number of consecutive Waves a contributor has participated in.
    function getStreak(address contributor) external view returns (uint32);
}

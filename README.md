# The Sustained Effort Loyalty Wave

A retention-focused reward mechanism that multiplies a contributor's earned points based on how many consecutive Wave cycles they have participated in. The longer a contributor stays active, the greater their point boost — up to a maximum of 1.5×.

---

## Overview

Most contribution reward systems treat every participant equally regardless of their history. The Sustained Effort Loyalty Wave changes that by introducing a **streak-based multiplier**: contributors who show up cycle after cycle are rewarded with compounding point bonuses, incentivising long-term engagement over one-off participation.

The multiplier starts at a neutral **1.0×** for new contributors and increases by **+0.1× for every consecutive Wave** they join, capping at **1.5×** (5 consecutive Waves).

| Consecutive Waves | Multiplier |
|:-----------------:|:----------:|
| 0 (new)           | 1.0×       |
| 1                 | 1.1×       |
| 2                 | 1.2×       |
| 3                 | 1.3×       |
| 4                 | 1.4×       |
| 5+                | 1.5× (cap) |

---

## Architecture

The system is split into two layers: an **off-chain History Provider** that reads participation data from a subgraph, and an **on-chain Loyalty Contract** that computes and exposes the multiplier.

```
┌─────────────────────────────────────────────────────────┐
│                     Off-Chain Layer                     │
│                                                         │
│   Drips Protocol                                        │
│   squeezeStreams() ──► Subgraph Indexer                 │
│                              │                          │
│                              ▼                          │
│                   historyProvider.ts                    │
│                   getStreak(userId)                     │
│                              │                          │
└──────────────────────────────┼──────────────────────────┘
                               │  consecutiveWaves (uint32)
┌──────────────────────────────┼──────────────────────────┐
│                     On-Chain Layer                      │
│                              ▼                          │
│                    IWaveHistory.sol                     │
│                    getStreak(address)                   │
│                              │                          │
│                              ▼                          │
│                    LoyaltyWave.sol                      │
│                    getLoyaltyMultiplier(address)        │
│                    → uint256 (1000–1500)                │
└─────────────────────────────────────────────────────────┘
```

### Components

**`contracts/IWaveHistory.sol`**
Interface that abstracts the streak data source. Decouples the multiplier logic from any specific history implementation, making it easy to swap in a live oracle or a test mock.

**`contracts/LoyaltyWave.sol`**
Core contract. Reads the contributor's streak via `IWaveHistory` and returns a scaled multiplier. Multipliers are expressed as basis points where `1000 = 1.0×`.

**`contracts/mocks/MockWaveHistory.sol`**
A test stub that lets you manually set any streak value per address without needing a live subgraph.

**`src/historyProvider.ts`**
Off-chain TypeScript service. Queries the subgraph for a contributor's `consecutiveWaves` count by inspecting indexed `squeezeStreams` events. Returns `0` safely for unknown contributors.

---

## How the Multiplier Works

The streak is fetched from `IWaveHistory.getStreak(contributor)` and fed into a simple linear formula:

```
multiplier = 1000 + (consecutiveWaves × 100)
```

The result is capped at `1500` to prevent unbounded inflation. Downstream reward contracts apply the multiplier like so:

```
finalPoints = (basePoints × multiplier) / 1000
```

---

## Code

### `LoyaltyWave.sol`

```solidity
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
```

### `IWaveHistory.sol`

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IWaveHistory {
    /// @notice Returns the number of consecutive Waves a contributor has participated in.
    function getStreak(address contributor) external view returns (uint32);
}
```

### `src/historyProvider.ts`

```typescript
const SUBGRAPH_URL = process.env.SUBGRAPH_URL ?? "https://api.thegraph.com/subgraphs/name/YOUR_SUBGRAPH";

const STREAK_QUERY = `
  query GetStreak($userId: String!) {
    contributor(id: $userId) {
      consecutiveWaves
    }
  }
`;

/**
 * Fetches the consecutive Wave streak for a contributor from the subgraph.
 * Returns 0 if the contributor has no history.
 */
export async function getStreak(userId: string): Promise<number> {
  const res = await fetch(SUBGRAPH_URL, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ query: STREAK_QUERY, variables: { userId } }),
  });

  const { data } = await res.json();
  return data?.contributor?.consecutiveWaves ?? 0;
}
```

---

## Getting Started

**Install dependencies**
```bash
npm install
```

**Compile contracts**
```bash
npx hardhat compile
```

**Run tests**
```bash
npx hardhat test
```

**Configure the subgraph endpoint**

Set the `SUBGRAPH_URL` environment variable to point at your deployed subgraph before running the history provider:
```bash
export SUBGRAPH_URL="https://api.thegraph.com/subgraphs/name/your-org/your-subgraph"
```

---

## Design Decisions

- **Basis-point scaling** (`1000` = 1.0×) avoids floating-point arithmetic entirely in Solidity, keeping gas costs low and precision exact.
- **Hard cap at 1.5×** prevents long-term contributors from accruing disproportionate advantages over newer participants.
- **Interface-driven history** (`IWaveHistory`) means the streak source is fully swappable — useful for migrating from a centralised oracle to a fully on-chain solution without redeploying the core contract.
- **Streak resets on missed Waves** — a contributor who skips a cycle loses their streak and returns to 1.0×, reinforcing the "sustained effort" requirement.

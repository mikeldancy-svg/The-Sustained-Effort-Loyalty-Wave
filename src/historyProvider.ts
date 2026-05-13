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

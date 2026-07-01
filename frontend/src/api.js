// Resolve the API endpoint from the Vite env var, with a sensible fallback so
// the app still runs if .env is missing.
const API_URL =
  import.meta.env.VITE_API_URL ||
  "https://1nani2u8ve.execute-api.us-east-2.amazonaws.com/prod/movers";

export async function fetchMovers() {
  const response = await fetch(API_URL);

  if (!response.ok) {
    throw new Error(`API returned ${response.status}`);
  }

  const data = await response.json();

  // API shape: { count, movers: [...] }. Sort newest-first defensively.
  const movers = Array.isArray(data.movers) ? data.movers : [];
  return [...movers].sort((a, b) => b.date.localeCompare(a.date));
}

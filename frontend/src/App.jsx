import { useEffect, useState } from "react";
import { fetchMovers } from "./api.js";
import MoverRow from "./components/MoverRow.jsx";

export default function App() {
  const [movers, setMovers] = useState([]);
  const [status, setStatus] = useState("loading"); // loading | ready | error
  const [error, setError] = useState(null);

  async function load() {
    setStatus("loading");
    setError(null);
    try {
      const data = await fetchMovers();
      setMovers(data);
      setStatus("ready");
    } catch (err) {
      setError(err.message);
      setStatus("error");
    }
  }

  useEffect(() => {
    load();
  }, []);

  // Largest absolute swing across the window, used to scale the inline bars.
  const maxAbs = movers.reduce(
    (max, m) => Math.max(max, Math.abs(m.percentChange)),
    0
  );

  return (
    <div className="page">
      <header className="header">
        <div>
          <h1>TRE Watchlist · Top Movers</h1>
          <p className="subtitle">
            The single biggest daily mover from AAPL, MSFT, GOOGL, AMZN, TSLA, NVDA.
          </p>
        </div>
        <button className="refresh" onClick={load} disabled={status === "loading"}>
          {status === "loading" ? "Refreshing…" : "Refresh"}
        </button>
      </header>

      {status === "loading" && <div className="state">Loading movers…</div>}

      {status === "error" && (
        <div className="state state-error">
          Couldn’t load data: {error}
          <button className="retry" onClick={load}>
            Retry
          </button>
        </div>
      )}

      {status === "ready" && movers.length === 0 && (
        <div className="state">No movers recorded yet.</div>
      )}

      {status === "ready" && movers.length > 0 && (
        <div className="card">
          <table className="movers">
            <thead>
              <tr>
                <th>Date</th>
                <th>Ticker</th>
                <th className="num">% Change</th>
                <th className="bar-col">Move</th>
                <th className="num">Close</th>
              </tr>
            </thead>
            <tbody>
              {movers.map((m) => (
                <MoverRow key={m.date} mover={m} maxAbs={maxAbs} />
              ))}
            </tbody>
          </table>
        </div>
      )}

      <footer className="footer">
        Last {movers.length} trading day{movers.length === 1 ? "" : "s"} · data via Massive
      </footer>
    </div>
  );
}

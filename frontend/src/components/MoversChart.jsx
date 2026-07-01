// A lightweight, dependency-free SVG bar chart of the currently visible top movers

function shortDay(iso) {
  const [y, m, d] = iso.split("-").map(Number);
  return new Date(y, m - 1, d).toLocaleDateString("en-US", {
    month: "short",
    day: "numeric",
  });
}

export default function MoversChart({ movers }) {
  if (movers.length === 0) return null;

  // App passes newest-first; a timeline reads better oldest → newest.
  const data = [...movers].reverse();
  const maxAbs =
    data.reduce((max, m) => Math.max(max, Math.abs(m.percentChange)), 0) || 1;

  const width = 720;
  const height = 220;
  const padX = 20;
  const topPad = 26; // room for the value label above the tallest bar
  const labelBand = 44; // room for ticker + date under the baseline
  const baseY = height - labelBand;
  const usableH = baseY - topPad;
  const slot = (width - padX * 2) / data.length;
  const barW = Math.min(40, slot * 0.5);

  return (
    <div className="chart card">
      <div className="chart-title">
        Daily top-mover swing · {data.length} day{data.length === 1 ? "" : "s"}
      </div>
      <svg
        viewBox={`0 0 ${width} ${height}`}
        className="chart-svg"
        role="img"
        aria-label="Daily top mover percent change"
      >
        <line
          x1={padX}
          y1={baseY}
          x2={width - padX}
          y2={baseY}
          className="chart-axis"
        />
        {data.map((m, i) => {
          const up = m.percentChange >= 0;
          const cx = padX + slot * i + slot / 2;
          const h = (Math.abs(m.percentChange) / maxAbs) * usableH;
          const y = baseY - h;
          return (
            <g key={m.date}>
              <rect
                x={cx - barW / 2}
                y={y}
                width={barW}
                height={h}
                rx={3}
                className={up ? "chart-bar up" : "chart-bar down"}
              />
              <text x={cx} y={y - 7} textAnchor="middle" className="chart-val">
                {up ? "+" : "−"}
                {Math.abs(m.percentChange).toFixed(1)}%
              </text>
              <text
                x={cx}
                y={baseY + 18}
                textAnchor="middle"
                className="chart-ticker"
              >
                {m.ticker}
              </text>
              <text
                x={cx}
                y={baseY + 34}
                textAnchor="middle"
                className="chart-date"
              >
                {shortDay(m.date)}
              </text>
            </g>
          );
        })}
      </svg>
    </div>
  );
}

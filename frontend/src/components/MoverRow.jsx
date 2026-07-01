// A single day's winning stock. Green for a gain, red for a loss, with an inline
// bar whose width is scaled against the largest move in the window.

const currency = new Intl.NumberFormat("en-US", {
  style: "currency",
  currency: "USD",
});

function formatDate(iso) {
  // iso like "2026-06-26"; render as "Jun 26, 2026" without timezone surprises.
  const [y, m, d] = iso.split("-").map(Number);
  return new Date(y, m - 1, d).toLocaleDateString("en-US", {
    year: "numeric",
    month: "short",
    day: "numeric",
  });
}

export default function MoverRow({ mover, maxAbs }) {
  // Weekend / holiday placeholder rows carry no price data.
  if (mover.closed) {
    return (
      <tr className="closed-row">
        <td className="date">{formatDate(mover.date)}</td>
        <td className="closed-note" colSpan={4}>
          Market closed
        </td>
      </tr>
    );
  }

  const gain = mover.percentChange >= 0;
  const tone = gain ? "up" : "down";
  const width = maxAbs > 0 ? (Math.abs(mover.percentChange) / maxAbs) * 100 : 0;
  const sign = gain ? "+" : "";

  return (
    <tr>
      <td className="date">{formatDate(mover.date)}</td>
      <td>
        <span className="ticker">{mover.ticker}</span>
      </td>
      <td className={`num pct ${tone}`}>
        {sign}
        {mover.percentChange.toFixed(2)}%
      </td>
      <td className="bar-col">
        <div className="bar-track">
          <div className={`bar-fill ${tone}`} style={{ width: `${width}%` }} />
        </div>
      </td>
      <td className="num">{currency.format(mover.closePrice)}</td>
    </tr>
  );
}

const S = {
  fill: "none",
  stroke: "currentColor",
  strokeWidth: 1.8,
  strokeLinecap: "round",
  strokeLinejoin: "round",
  viewBox: "0 0 24 24",
} as const;
export const Up = () => (
  <svg {...S} stroke="#fff" strokeWidth={2.2}>
    <path d="M12 19V5M5.5 11.5 12 5l6.5 6.5" />
  </svg>
);
export const Plus = () => (
  <svg {...S}>
    <path d="M12 5v14M5 12h14" />
  </svg>
);
export const Home = () => (
  <svg {...S}>
    <path d="M3 11 12 4l9 7v9H3z" />
  </svg>
);
export const Chat = () => (
  <svg {...S}>
    <path d="M4 5h16v11H9l-5 4z" />
  </svg>
);
export const Back = () => (
  <svg {...S}>
    <path d="M15 5l-7 7 7 7" />
  </svg>
);
export const Search = () => (
  <svg {...S}>
    <circle cx="11" cy="11" r="6.5" />
    <path d="m20 20-4-4" />
  </svg>
);
export const Logo = () => (
  <svg viewBox="0 0 24 24" fill="currentColor">
    <circle cx="12" cy="12" r="3.4" />
    {Array.from({ length: 8 }, (_, i) => {
      const a = (i / 8) * Math.PI * 2;
      return (
        <line
          key={i}
          x1={12 + 6 * Math.cos(a)}
          y1={12 + 6 * Math.sin(a)}
          x2={12 + 9.5 * Math.cos(a)}
          y2={12 + 9.5 * Math.sin(a)}
          stroke="currentColor"
          strokeWidth="1.6"
          strokeLinecap="round"
        />
      );
    })}
  </svg>
);

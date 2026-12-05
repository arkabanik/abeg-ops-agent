import gsap from "gsap";

export const REVEAL = "expo.out"; // ≈ cubic-bezier(0.16,1,0.3,1)
export const LIFT = "power4.out"; // ≈ cubic-bezier(0.22,1,0.36,1)
export const reduced = () => window.matchMedia("(prefers-reduced-motion: reduce)").matches;
export const D = () => (window.matchMedia("(max-width: 680px)").matches ? 0.7 : 1);

/** Masked headline reveal: translateY(108%) -> 0, opacity at 14%. */
export function revealLines(tl: gsap.core.Timeline, lines: Element[], at: number) {
  lines.forEach((el, i) => {
    tl.fromTo(
      el,
      { yPercent: 108, opacity: 0 },
      { yPercent: 0, opacity: 1, duration: 0.95, ease: REVEAL },
      at + i * 0.09,
    );
  });
}
/** Fonts ready or 400ms, whichever first (avoids FOUT mid-tween). */
export const fontsReady = () => Promise.race([document.fonts.ready, new Promise((r) => setTimeout(r, 400))]);

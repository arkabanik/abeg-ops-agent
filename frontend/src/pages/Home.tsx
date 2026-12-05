import { useRef, useState } from "react";
import { useNavigate } from "react-router-dom";
import gsap from "gsap";
import { useGSAP } from "@gsap/react";
import { api } from "../lib/api";
import { D, LIFT, REVEAL, fontsReady, reduced } from "../lib/motion";
import Shell from "../components/Shell";
import Composer from "../components/Composer";

gsap.registerPlugin(useGSAP);

const greeting = () => {
  const h = new Date().getHours();
  return h < 12 ? "Good Morning" : h < 18 ? "Good Afternoon" : "Good Evening";
};

export default function Home() {
  const root = useRef<HTMLDivElement>(null);
  const nav = useNavigate();
  const [text, setText] = useState("");
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState("");

  useGSAP(
    () => {
      const html = document.documentElement;
      const done = () => html.classList.remove("entrance");
      if (reduced()) {
        done();
        return;
      }
      let tl: gsap.core.Timeline | undefined;
      let dead = false;
      fontsReady().then(() => {
        if (dead) return;
        const g = (s: string) => gsap.utils.toArray<HTMLElement>(s, root.current!);
        const d = D();
        tl = gsap.timeline({
          onComplete: () => {
            gsap.set(g("[data-enter], .w"), { clearProps: "all" });
            done();
          },
        });
        tl.fromTo(
          g(".rail [data-enter]"),
          { opacity: 0, y: 10 },
          { opacity: 1, y: 0, duration: 0.5, ease: LIFT, stagger: 0.05 },
          0,
        );
        tl.fromTo(
          g(".topbar [data-enter]"),
          { opacity: 0, y: 10 },
          { opacity: 1, y: 0, duration: 0.5, ease: LIFT, stagger: 0.06 },
          0.1,
        );
        tl.fromTo(g(".greet"), { opacity: 0, y: 10 * d }, { opacity: 1, y: 0, duration: 0.5, ease: LIFT }, 0.2);
        tl.fromTo(
          g(".w"),
          { yPercent: 110, opacity: 0 },
          { yPercent: 0, opacity: 1, duration: 0.8, ease: REVEAL, stagger: 0.07 },
          0.3,
        );
        tl.fromTo(g(".sub"), { opacity: 0, y: 12 * d }, { opacity: 1, y: 0, duration: 0.6, ease: LIFT }, 0.6);
        tl.fromTo(
          g(".composer"),
          { opacity: 0, y: 20 * d, scale: 0.985 },
          { opacity: 1, y: 0, scale: 1, duration: 0.8, ease: REVEAL },
          0.7,
        );
      });
      return () => {
        dead = true;
        tl?.kill();
      };
    },
    { scope: root },
  );

  async function submit() {
    const v = text.trim();
    if (!v || busy) return;
    setBusy(true);
    setErr("");
    try {
      const c = await api.createConversation();
      nav(`/chat/${c.thread_id}`, { state: { first: v } });
    } catch (e) {
      setErr(e instanceof Error ? `Couldn't reach the assistant (${e.message}).` : "Something went wrong.");
      setBusy(false);
    }
  }

  return (
    <div ref={root} style={{ display: "contents" }}>
      <Shell>
        <div className="stage">
          <div className="col">
            <p className="greet" data-enter>
              {greeting()}
            </p>
            <h1 className="headline">
              {["What's", "on", "your", "mind?"].map((w) => (
                <span key={w} className="w-mask">
                  <span className="w">{w}</span>
                </span>
              ))}
            </h1>
            <p className="sub" data-enter>
              Look up customers and orders, and get answers you can act on.
            </p>
            <Composer value={text} onChange={setText} onSubmit={submit} disabled={busy} error={err} />
          </div>
        </div>
      </Shell>
    </div>
  );
}

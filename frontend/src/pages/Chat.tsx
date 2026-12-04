import { useCallback, useEffect, useRef, useState } from "react";
import { useLocation, useNavigate, useParams } from "react-router-dom";
import { AnimatePresence, motion } from "framer-motion";
import ReactMarkdown from "react-markdown";
import remarkGfm from "remark-gfm";
import { ApiError, api, toRun, type Message } from "../lib/api";
import RunDetails from "../components/RunDetails";
import Shell from "../components/Shell";
import Composer from "../components/Composer";

export default function Chat() {
  const { threadId } = useParams();
  const nav = useNavigate();
  const loc = useLocation();
  const [msgs, setMsgs] = useState<Message[]>([]);
  const [text, setText] = useState("");
  const [pending, setPending] = useState(false);
  const [error, setError] = useState("");
  const bottom = useRef<HTMLDivElement>(null);
  const started = useRef<string | null>(null);

  const send = useCallback(async (id: string, q: string) => {
    setError("");
    setPending(true);
    setMsgs((m) => [...m, { role: "user", content: q, turn: m.length }]);
    try {
      const r = await api.ask(id, q);
      setMsgs((m) => [
        ...m,
        {
          role: "assistant",
          content: r.agent_output.output ?? "No answer was returned.",
          turn: r.agent_meta.turn,
          run: toRun(r),
        },
      ]);
    } catch (e) {
      setError(
        e instanceof ApiError && e.status === 409
          ? "Still answering the previous question — hold on a moment."
          : e instanceof Error
            ? e.message
            : "Something went wrong.",
      );
    } finally {
      setPending(false);
    }
  }, []);

  useEffect(() => {
    setMsgs([]);
    setError("");
    if (!threadId) return;
    const first = (loc.state as { first?: string } | null)?.first;
    if (first && started.current !== threadId) {
      started.current = threadId;
      window.history.replaceState({}, "");
      send(threadId, first);
      return;
    }
    api
      .messages(threadId)
      .then(setMsgs)
      .catch((e) => {
        if (e instanceof ApiError && e.status === 404) nav("/chat", { replace: true });
        else setError(e.message);
      });
  }, [threadId]); // eslint-disable-line react-hooks/exhaustive-deps

  useEffect(() => {
    bottom.current?.scrollIntoView({ behavior: "smooth", block: "end" });
  }, [msgs, pending]);

  async function submit() {
    const q = text.trim();
    if (!q || pending) return;
    setText("");
    if (threadId) return send(threadId, q);
    try {
      const c = await api.createConversation();
      nav(`/chat/${c.thread_id}`, { state: { first: q } });
    } catch (e) {
      setError(e instanceof Error ? e.message : "Couldn't start a conversation.");
      setText(q);
    }
  }

  return (
    <Shell crumb={threadId ? "Conversation" : "New chat"}>
      <div className="stage" style={{ alignItems: "stretch" }}>
        <div
          className="msgs"
          style={{ margin: "0 auto", padding: "8px 0 24px", display: "flex", flexDirection: "column", gap: 24 }}
        >
          {msgs.length === 0 && !pending && (
            <p className="empty" style={{ textAlign: "center", marginTop: "12vh" }}>
              Ask about customers and orders — I'll look it up.
            </p>
          )}
          <AnimatePresence initial={false}>
            {msgs.map((m, i) => (
              <motion.div
                key={`${m.turn}-${m.role}-${i}`}
                initial={{ opacity: 0, y: 12 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ duration: 0.4, ease: [0.22, 1, 0.36, 1] }}
                className={`flex ${m.role === "user" ? "justify-end" : "justify-start"}`}
              >
                <div className={m.role === "user" ? "max-w-[80%] rounded-2xl bg-[#1D1D1D] px-4 py-2.5" : "w-full"}>
                  <div className="prose-chat text-[15px] leading-relaxed">
                    <ReactMarkdown remarkPlugins={[remarkGfm]}>{m.content}</ReactMarkdown>
                  </div>
                  {m.role !== "user" && m.run && <RunDetails run={m.run} />}
                </div>
              </motion.div>
            ))}
            {pending && (
              <motion.div
                key="p"
                initial={{ opacity: 0 }}
                animate={{ opacity: 1 }}
                exit={{ opacity: 0 }}
                className="flex items-center gap-1.5 text-sm text-neutral-500"
              >
                {[0, 1, 2].map((i) => (
                  <span key={i} className="thinking-dot" style={{ animationDelay: `${i * 0.15}s` }} />
                ))}
                <span className="ml-2">Thinking…</span>
              </motion.div>
            )}
          </AnimatePresence>
          {error && (
            <p role="alert" className="text-sm text-red-400">
              {error}
            </p>
          )}
          <div ref={bottom} />
        </div>
      </div>
      <div
        style={{
          width: "min(calc(760 * var(--u) + 120px), 100%)",
          margin: "0 auto",
          padding: "0 16px 20px",
          position: "relative",
          left: "calc(var(--rail) / -2)",
        }}
      >
        <Composer value={text} onChange={setText} onSubmit={submit} disabled={pending} />
      </div>
    </Shell>
  );
}

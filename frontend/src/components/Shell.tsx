import { useEffect, useState, type ReactNode } from "react";
import { Link, NavLink, useLocation } from "react-router-dom";
import { AnimatePresence, motion } from "framer-motion";
import { useAuth } from "../lib/auth";
import { api, type Conversation } from "../lib/api";
import { Chat, Home, Plus, Search } from "./icons";

function ago(iso: string) {
  const s = Math.max(0, (Date.now() - new Date(iso).getTime()) / 1000);
  if (s < 60) return "just now";
  if (s < 3600) return `${Math.floor(s / 60)}m ago`;
  if (s < 86400) return `${Math.floor(s / 3600)}h ago`;
  return `${Math.floor(s / 86400)}d ago`;
}

export default function Shell({ crumb, children }: { crumb?: string; children: ReactNode }) {
  const loc = useLocation();
  const { session, signOut } = useAuth();
  const [open, setOpen] = useState(false);
  const [convs, setConvs] = useState<Conversation[] | null>(null);
  const [q, setQ] = useState("");
  const [up, setUp] = useState<boolean | null>(null);

  useEffect(() => {
    let live = true;
    const ping = () =>
      api
        .health()
        .then(() => live && setUp(true))
        .catch(() => live && setUp(false));
    ping();
    const t = setInterval(ping, 15000);
    return () => {
      live = false;
      clearInterval(t);
    };
  }, []);

  // (re)load whenever the panel opens or the route changes while open
  useEffect(() => {
    if (!open) return;
    api
      .listConversations()
      .then((c) => setConvs([...c].sort((a, b) => b.updated_at.localeCompare(a.updated_at))))
      .catch(() => setConvs([]));
  }, [open, loc.pathname]);

  useEffect(() => {
    const k = (e: KeyboardEvent) => e.key === "Escape" && setOpen(false);
    window.addEventListener("keydown", k);
    return () => window.removeEventListener("keydown", k);
  }, []);

  const list = (convs ?? []).filter((c) => c.title.toLowerCase().includes(q.toLowerCase()));

  return (
    <div className="shell">
      <div className="glow" />
      <aside className="rail">
        <NavLink
          to="/"
          end
          className={({ isActive }) => `tile ${isActive && !open ? "active" : ""}`}
          data-enter
          aria-label="Home"
          title="Home"
          onClick={() => setOpen(false)}
        >
          <Home />
        </NavLink>
        <button
          className={`tile ${open ? "active" : ""}`}
          data-enter
          aria-label="Conversations"
          aria-expanded={open}
          title="Conversations"
          onClick={() => setOpen((o) => !o)}
        >
          <Chat />
        </button>
      </aside>

      <AnimatePresence>
        {open && (
          <>
            <motion.div
              className="scrim"
              initial={{ opacity: 0 }}
              animate={{ opacity: 1 }}
              exit={{ opacity: 0 }}
              onClick={() => setOpen(false)}
            />
            <motion.aside
              className="drawer"
              aria-label="Conversations"
              initial={{ x: -24, opacity: 0 }}
              animate={{ x: 0, opacity: 1 }}
              exit={{ x: -24, opacity: 0 }}
              transition={{ duration: 0.3, ease: [0.22, 1, 0.36, 1] }}
            >
              <div className="drawer-head">
                <h2>Conversations</h2>
                <Link to="/" className="tile" aria-label="New chat" title="New chat" onClick={() => setOpen(false)}>
                  <Plus />
                </Link>
              </div>
              <label className="search">
                <Search />
                <input
                  value={q}
                  onChange={(e) => setQ(e.target.value)}
                  placeholder="Search chats..."
                  aria-label="Search chats"
                />
              </label>
              <nav className="drawer-list">
                {convs === null && <p className="empty">Loading…</p>}
                {convs && list.length === 0 && <p className="empty">{q ? "No matches." : "No conversations yet."}</p>}
                {list.map((c) => (
                  <NavLink
                    key={c.thread_id}
                    to={`/chat/${c.thread_id}`}
                    onClick={() => setOpen(false)}
                    className={({ isActive }) => `drawer-item ${isActive ? "on" : ""}`}
                  >
                    <span>{c.title || "New conversation"}</span>
                    <small>{ago(c.updated_at)}</small>
                  </NavLink>
                ))}
              </nav>
            </motion.aside>
          </>
        )}
      </AnimatePresence>

      <div className="main">
        <header className="topbar">
          <div className="crumbs" data-enter>
            <span>Home</span>
            <span>›</span>
            <b>{crumb ?? "What's on your mind"}</b>
          </div>
          <span style={{ marginLeft: "auto" }} data-enter className={`pill ${up ? "" : "off"}`}>
            <i />
            {up === null ? "Connecting…" : up ? "Assistant online" : "Assistant offline"}
          </span>
          <button className="signout" onClick={signOut} title={session?.user.email ?? undefined}>
            Sign out
          </button>
        </header>
        {children}
      </div>
    </div>
  );
}

import { useState } from "react";
import { AnimatePresence, motion } from "framer-motion";
import type { Run } from "../lib/api";

export default function RunDetails({ run }: { run: Run }) {
  const [open, setOpen] = useState(false);
  const failed = run.output?.status === "FAILED";
  const ids = run.output?.record_ids ?? [];
  const dur = `${(run.duration_ms / 1000).toFixed(1)}s`;
  return (
    <div className="mt-2 text-xs text-neutral-500">
      <button
        onClick={() => setOpen((o) => !o)}
        className="flex items-center gap-2 hover:text-neutral-300 transition-colors"
        aria-expanded={open}
      >
        <span
          className={`h-1.5 w-1.5 rounded-full ${failed ? "bg-red-400" : run.source === "cache" ? "bg-sky-400" : "bg-[#2F6BFF]"}`}
        />
        {failed ? "failed" : run.source === "cache" ? "cached" : "agent"} · {dur} · {run.total_token.toLocaleString()}{" "}
        tokens
        {run.tools.length > 0 && ` · ${run.tools.length} tool${run.tools.length > 1 ? "s" : ""}`}
        <span aria-hidden>{open ? "▴" : "▾"}</span>
      </button>
      <AnimatePresence initial={false}>
        {open && (
          <motion.div
            initial={{ height: 0, opacity: 0 }}
            animate={{ height: "auto", opacity: 1 }}
            exit={{ height: 0, opacity: 0 }}
            className="overflow-hidden"
          >
            <div className="mt-2 rounded-lg border border-white/10 p-3 space-y-2">
              <div className="flex justify-between gap-4">
                <span>
                  Turn {run.turn} · {new Date(run.started_at).toLocaleString()}
                </span>
                <span>run {run.run_id.slice(0, 8)}</span>
              </div>
              {run.tools.length === 0 && (
                <div>{run.source === "cache" ? "Answered from cache — no tools called." : "No tools called."}</div>
              )}
              {run.tools.map((t, i) => (
                <div key={i} className="flex justify-between gap-4">
                  <span className="text-neutral-300">{t.tool_name ?? t.tool_id}</span>
                  <span className={t.status === "FAILED" ? "text-red-400" : ""}>
                    {t.status ?? ""}
                    {t.returned != null && ` · ${t.returned}${t.total != null ? `/${t.total}` : ""} rows`}
                    {t.has_more && " · more available"}
                    {t.duration_ms != null && ` · ${t.duration_ms}ms`}
                    {t.error_code && ` · ${t.error_code}`}
                  </span>
                </div>
              ))}
              {ids.length > 0 && (
                <div className="border-t border-white/5 pt-2 flex flex-wrap gap-1.5 items-center">
                  <span>Records:</span>
                  {ids.map((id) => (
                    <code key={id} className="rounded bg-white/5 px-1.5 py-0.5 text-neutral-300">
                      {id}
                    </code>
                  ))}
                </div>
              )}
              {run.output?.has_more && <div className="text-amber-300/80">More results exist than were shown.</div>}
              {Object.entries(run.usage_by_model).map(([m, u]) => (
                <div key={m} className="flex justify-between gap-4 border-t border-white/5 pt-2">
                  <span>{m}</span>
                  <span>
                    {u.input_tokens} in · {u.output_tokens} out
                  </span>
                </div>
              ))}
            </div>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}

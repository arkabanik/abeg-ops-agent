import { supabase } from "./supabase";

const BASE = (import.meta.env.VITE_API_BASE as string | undefined)?.replace(/\/$/, "") ?? "";

export interface Conversation {
  thread_id: string;
  title: string;
  created_at: string;
  updated_at: string;
}
export interface ToolCall {
  tool_id?: string | null;
  tool_name?: string | null;
  duration_ms?: number | null;
  error_code?: string | null;
  returned?: number | null;
  total?: number | null;
  has_more?: boolean | null;
  status?: "SUCCESS" | "FAILED" | null;
}
export interface RunMeta {
  run_id: string;
  thread_id: string;
  turn: number;
  source: "agent" | "cache";
  started_at: string;
  duration_ms: number;
  tools: ToolCall[];
  usage_by_model: Record<string, { input_tokens: number; output_tokens: number; total_tokens: number }>;
  total_token: number;
}
export interface AgentResult {
  agent_meta: RunMeta;
  agent_output: { output: string | null; status: "SUCCESS" | "FAILED"; record_ids: string[]; has_more: boolean };
}
export type RunOutput = AgentResult["agent_output"];
export type Run = RunMeta & { output?: Omit<RunOutput, "output"> };
interface RawMessage {
  role: string;
  content: string;
  turn: number;
  run?: { agent_meta?: RunMeta; agent_output?: RunOutput } | null;
}
export interface Message {
  role: string;
  content: string;
  turn: number;
  run?: Run | null;
}

/** The API nests run details as {agent_meta, agent_output}; flatten once so the UI has one shape. */
export const toRun = (r: { agent_meta?: RunMeta; agent_output?: RunOutput } | null | undefined): Run | null =>
  r?.agent_meta ? { ...r.agent_meta, output: r.agent_output } : null;

export class ApiError extends Error {
  constructor(
    public status: number,
    message: string,
  ) {
    super(message);
  }
}

async function req<T>(path: string, init?: RequestInit): Promise<T> {
  const { data } = await supabase.auth.getSession();
  const token = data.session?.access_token;
  const res = await fetch(`${BASE}/api${path}`, {
    ...init,
    headers: { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}) },
  });
  if (res.status === 401) {
    // token rejected by the API: drop the local session so RequireAuth sends the user to /login
    await supabase.auth.signOut();
  }
  if (!res.ok) {
    let detail = res.statusText;
    try {
      const j = await res.json();
      detail = typeof j.detail === "string" ? j.detail : JSON.stringify(j.detail);
    } catch {
      /* ignore */
    }
    throw new ApiError(res.status, detail);
  }
  return res.json() as Promise<T>;
}

export const api = {
  health: () => req<{ status: string }>("/health"),
  listConversations: () => req<Conversation[]>("/conversations"),
  createConversation: () => req<Conversation>("/conversations", { method: "POST" }),
  messages: (id: string) =>
    req<RawMessage[]>(`/conversations/${id}/messages`).then((ms): Message[] =>
      ms.map((m) => ({ ...m, run: toRun(m.run) })),
    ),
  ask: (id: string, question: string) =>
    req<AgentResult>(`/conversations/${id}/messages`, { method: "POST", body: JSON.stringify({ question }) }),
};

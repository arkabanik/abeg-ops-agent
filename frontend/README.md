# ABEG ops assistant — frontend

React 19 + Vite + Tailwind v4 + GSAP + Framer Motion. Independent of the Python backend; talks to it only via `/api/*`.

## Develop

    cp .env.example .env   # required: set VITE_SUPABASE_URL and VITE_SUPABASE_PUBLISHABLE_KEY
    npm install
    npm run dev            # http://localhost:5173, proxies /api -> http://127.0.0.1:8000

Start the API: `uv run uvicorn api.app:app --host 127.0.0.1 --port 8000` (repo root).

## Build / deploy

    npm run build          # static files in dist/
    docker build -t abeg-frontend .
    docker run -p 8080:80 -e API_UPSTREAM=http://<api-host>:8000 abeg-frontend

nginx serves the SPA and reverse-proxies `/api/` to `API_UPSTREAM`, so no CORS config is needed.
Alternatively host `dist/` on any CDN and set `VITE_API_BASE` at build time (then enable CORS on the API).

## Routes

- `/` landing (hero + features; the hero composer starts a real conversation)
- `/chat`, `/chat/:threadId` chat with history sidebar and per-answer run details (tools, tokens, latency)
- `/login` Supabase email/password sign in / sign up; all other routes require a session, and API calls send the access token as `Authorization: Bearer`

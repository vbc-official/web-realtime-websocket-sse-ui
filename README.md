# Resilient Real-Time UI Updates via WebSockets and SSE (Cập nhật UI Thời gian Thực Bền bỉ qua WebSockets và SSE)

> **Category / Danh mục:** Frontend & Web Engineering | **Repository:** `vbc-official/web-realtime-websocket-sse-ui` | **License:** MIT

- **EN:** Implements resilient real-time frontend streams using WebSockets or Server-Sent Events (SSE) with exponential backoff reconnection, heartbeat checks, message deduplication, and batched UI rendering.
- **VI:** **Cập nhật UI Thời gian Thực Bền bỉ qua WebSockets và SSE** - Triển khai luồng dữ liệu thời gian thực ổn định trên frontend bằng WebSockets hoặc Server-Sent Events (SSE) với kết nối lại exponential backoff, heartbeat, khử trùng lặp và gộp render UI.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Resilient Real-Time UI Updates via WebSockets and SSE** (**Cập nhật UI Thời gian Thực Bền bỉ qua WebSockets và SSE**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- Building live dashboards, notifications, chat, collaborative indicators, or AI token-streaming UIs.
- Choosing between Server-Sent Events (SSE) for unidirectional streams and WebSockets for bidirectional low-latency messaging.
- Fixing reconnect storms, duplicate message handling, or UI freezes caused by high-frequency message bursts.
- Integrating real-time delta events cleanly into TanStack Query caches or Zustand stores.

**Sample Prompts (EN / VI):**
- *"Use `web-realtime-websocket-sse-ui` to execute Resilient Real-Time UI Updates via WebSockets and SSE for my current project."*
- *"Áp dụng skill `web-realtime-websocket-sse-ui` (Cập nhật UI Thời gian Thực Bền bỉ qua WebSockets và SSE) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Resilient Real-Time UI Updates via WebSockets and SSE."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Prefer SSE (`EventSource` or `fetch` stream) for unidirectional server-to-client updates (notifications, AI streams, tickers) and WebSockets only when bidirectional messaging is needed.
- Always implement exponential backoff with random jitter on reconnect so server restarts do not cause thundering-herd storms.
- Batch high-frequency incoming messages (e.g., > 10/sec) using `requestAnimationFrame` or short micro-buffers before committing React state updates.
- Handle sequence IDs, idempotency keys, and full state resync on reconnect so missed messages during offline gaps never leave stale UI.

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Transport & Protocol** | SSE (`EventSource` / `fetch` streaming) or WebSocket (`wss://`), plus auth mechanism (cookies vs. short-lived ticket). |
| **Event Schema & Rate** | Message types, sequence/version fields, and expected peak messages per second. |
| **UI State Integration** | Whether events patch TanStack Query cache, append to a virtualized log, or update Zustand state. |
| **Connection Lifecycle Rules** | Behavior on tab backgrounding, network offline/online events, and logout. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Transport & Protocol": "<SSE (`EventSource` / `fetch` streaming) or WebSo>",
  "Event Schema & Rate": "<Message types, sequence/version fields, and expe>",
  "UI State Integration": "<Whether events patch TanStack Query cache, appen>",
  "Connection Lifecycle Rules": "<Behavior on tab backgrounding, network offline/o>"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

### Step 1: Select Transport and Authenticate Safely
  - Choose SSE for server-push streams or WebSockets for bidirectional channels; authenticate via `HttpOnly` cookies or a short-lived one-time WS ticket (never put long-lived JWTs in WS query strings).
  - Expose explicit connection status (`connecting`, `open`, `reconnecting`, `offline`, `closed`) to the UI.

### Step 2: Build Reconnection with Exponential Backoff + Jitter
  - Implement bounded exponential backoff (`min(maxDelay, baseDelay * 2^attempt) + randomJitter`) and reset attempt count only after a healthy open/heartbeat.
  - Listen to `window` `online`/`offline` events to pause retries while offline and reconnect immediately when network returns.

### Step 3: Ensure Idempotency, Ordering, and Gap Recovery
  - Track `lastEventId` / sequence numbers; drop duplicate/out-of-order stale events and trigger a REST/Query invalidation resync if a sequence gap is detected.
  - Validate incoming JSON payloads safely (`try/catch` + schema check) so malformed frames never crash the stream loop.

### Step 4: Throttle and Batch High-Frequency UI Commits
  - Buffer rapid bursts in a mutable queue and flush once per `requestAnimationFrame` (or every 100ms) into Zustand or `queryClient.setQueryData`.
  - Cap in-memory stream logs to a fixed window to prevent unbounded memory growth.

### Step 5: Verify Clean Teardown and Network Chaos Resilience
  - Close sockets/streams cleanly on component unmount and user logout (`socket.close(1000)` / `abortController.abort()`).
  - Simulate server disconnects, DevTools Offline toggles, and 50 msgs/sec bursts to verify smooth recovery and UI responsiveness.

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- Backoff Formula: `delay = Math.min(30000, 1000 * 2 ** attempt) * (0.5 + Math.random() * 0.5)` prevents synchronized client reconnect spikes.
- Frame Batching Rule: never call `setState` synchronously on every WebSocket message if burst rate can exceed 15 messages/second.
- Resync Rule: on every reconnect after a disconnect > 0s, invalidate stale REST/Query snapshots or pass `Last-Event-ID`.

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Putting bearer JWTs in `wss://api.example.com?token=...`, which leaks credentials into server access logs and proxy histories.
- [!] Opening a new WebSocket inside a component `useEffect` that re-runs on prop changes without closing the previous connection, creating duplicate listeners.
- [!] Assuming WebSocket `close` events always fire immediately on silent Wi-Fi drops without implementing application-level ping/pong heartbeat timeouts.

### Verification Checklist
- [ ] Resilient SSE or WebSocket client manager with connection state machine.
- [ ] Exponential backoff + jitter reconnect and `online`/`offline` listeners.
- [ ] Idempotent message handler with sequence-gap resync and rAF/interval batching.
- [ ] Verified clean teardown on unmount/logout and burst-load stability.

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/web-realtime-websocket-sse-ui.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\web-realtime-websocket-sse-ui` (Windows) or `~/.gemini/config/plugins/web-realtime-websocket-sse-ui` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/web-realtime-websocket-sse-ui/` into `.agents/skills/web-realtime-websocket-sse-ui` or `.claude/skills/web-realtime-websocket-sse-ui`.

### Repository Layout / Cấu trúc tệp
```text
web-realtime-websocket-sse-ui/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/web-realtime-websocket-sse-ui/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).

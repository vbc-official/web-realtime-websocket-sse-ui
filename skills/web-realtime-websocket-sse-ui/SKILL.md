---
name: web-realtime-websocket-sse-ui
description: >-
  Use when: Building live dashboards, notifications, chat, collaborative indicators, or AI token-streaming UIs. Implements resilient real-time frontend streams using WebSockets or Server-Sent Events (SSE) with exponential backoff reconnection, heartbeat checks, message deduplication, and batched UI rendering. Produces: Resilient SSE or WebSocket client manager with connection state machine. | Kích hoạt khi cần: Cập nhật UI Thời gian Thực Bền bỉ qua WebSockets và SSE - Triển khai luồng dữ liệu thời gian thực ổn định trên frontend bằng WebSockets hoặc Server-Sent Events (SSE) với kết nối lại exponential backoff, heartbeat, khử trùng lặp và gộp render UI..
---

# Resilient Real-Time UI Updates via WebSockets and SSE (Cập nhật UI Thời gian Thực Bền bỉ qua WebSockets và SSE)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** Frontend & Web Engineering | **Repository:** `vbc-official/web-realtime-websocket-sse-ui`
> **VI Summary:** Triển khai luồng dữ liệu thời gian thực ổn định trên frontend bằng WebSockets hoặc Server-Sent Events (SSE) với kết nối lại exponential backoff, heartbeat, khử trùng lặp và gộp render UI.

## 1. When to Use / Khi nào kích hoạt
- Building live dashboards, notifications, chat, collaborative indicators, or AI token-streaming UIs.
- Choosing between Server-Sent Events (SSE) for unidirectional streams and WebSockets for bidirectional low-latency messaging.
- Fixing reconnect storms, duplicate message handling, or UI freezes caused by high-frequency message bursts.
- Integrating real-time delta events cleanly into TanStack Query caches or Zustand stores.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Prefer SSE (`EventSource` or `fetch` stream) for unidirectional server-to-client updates (notifications, AI streams, tickers) and WebSockets only when bidirectional messaging is needed.
- Always implement exponential backoff with random jitter on reconnect so server restarts do not cause thundering-herd storms.
- Batch high-frequency incoming messages (e.g., > 10/sec) using `requestAnimationFrame` or short micro-buffers before committing React state updates.
- Handle sequence IDs, idempotency keys, and full state resync on reconnect so missed messages during offline gaps never leave stale UI.

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Transport & Protocol** | SSE (`EventSource` / `fetch` streaming) or WebSocket (`wss://`), plus auth mechanism (cookies vs. short-lived ticket). |
| **Event Schema & Rate** | Message types, sequence/version fields, and expected peak messages per second. |
| **UI State Integration** | Whether events patch TanStack Query cache, append to a virtualized log, or update Zustand state. |
| **Connection Lifecycle Rules** | Behavior on tab backgrounding, network offline/online events, and logout. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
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

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- Backoff Formula: `delay = Math.min(30000, 1000 * 2 ** attempt) * (0.5 + Math.random() * 0.5)` prevents synchronized client reconnect spikes.
- Frame Batching Rule: never call `setState` synchronously on every WebSocket message if burst rate can exceed 15 messages/second.
- Resync Rule: on every reconnect after a disconnect > 0s, invalidate stale REST/Query snapshots or pass `Last-Event-ID`.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Putting bearer JWTs in `wss://api.example.com?token=...`, which leaks credentials into server access logs and proxy histories.
- [!] Opening a new WebSocket inside a component `useEffect` that re-runs on prop changes without closing the previous connection, creating duplicate listeners.
- [!] Assuming WebSocket `close` events always fire immediately on silent Wi-Fi drops without implementing application-level ping/pong heartbeat timeouts.

### Verification Checklist
- [ ] Resilient SSE or WebSocket client manager with connection state machine.
- [ ] Exponential backoff + jitter reconnect and `online`/`offline` listeners.
- [ ] Idempotent message handler with sequence-gap resync and rAF/interval batching.
- [ ] Verified clean teardown on unmount/logout and burst-load stability.

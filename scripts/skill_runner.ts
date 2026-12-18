import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
  "id": "024",
  "slug": "web-realtime-websocket-sse-ui",
  "title": "Resilient Real-Time UI Updates via WebSockets and SSE",
  "description": "Implements resilient real-time frontend streams using WebSockets or Server-Sent Events (SSE) with exponential backoff reconnection, heartbeat checks, message deduplication, and batched UI rendering.",
  "category": "Frontend & Web Engineering",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Transport & Protocol",
      "detail": "SSE (`EventSource` / `fetch` streaming) or WebSocket (`wss://`), plus auth mechanism (cookies vs. short-lived ticket)."
    },
    {
      "field": "Event Schema & Rate",
      "detail": "Message types, sequence/version fields, and expected peak messages per second."
    },
    {
      "field": "UI State Integration",
      "detail": "Whether events patch TanStack Query cache, append to a virtualized log, or update Zustand state."
    },
    {
      "field": "Connection Lifecycle Rules",
      "detail": "Behavior on tab backgrounding, network offline/online events, and logout."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Select Transport and Authenticate Safely",
      "actions": [
        "Choose SSE for server-push streams or WebSockets for bidirectional channels; authenticate via `HttpOnly` cookies or a short-lived one-time WS ticket (never put long-lived JWTs in WS query strings).",
        "Expose explicit connection status (`connecting`, `open`, `reconnecting`, `offline`, `closed`) to the UI."
      ]
    },
    {
      "stepTitle": "Build Reconnection with Exponential Backoff + Jitter",
      "actions": [
        "Implement bounded exponential backoff (`min(maxDelay, baseDelay * 2^attempt) + randomJitter`) and reset attempt count only after a healthy open/heartbeat.",
        "Listen to `window` `online`/`offline` events to pause retries while offline and reconnect immediately when network returns."
      ]
    },
    {
      "stepTitle": "Ensure Idempotency, Ordering, and Gap Recovery",
      "actions": [
        "Track `lastEventId` / sequence numbers; drop duplicate/out-of-order stale events and trigger a REST/Query invalidation resync if a sequence gap is detected.",
        "Validate incoming JSON payloads safely (`try/catch` + schema check) so malformed frames never crash the stream loop."
      ]
    },
    {
      "stepTitle": "Throttle and Batch High-Frequency UI Commits",
      "actions": [
        "Buffer rapid bursts in a mutable queue and flush once per `requestAnimationFrame` (or every 100ms) into Zustand or `queryClient.setQueryData`.",
        "Cap in-memory stream logs to a fixed window to prevent unbounded memory growth."
      ]
    },
    {
      "stepTitle": "Verify Clean Teardown and Network Chaos Resilience",
      "actions": [
        "Close sockets/streams cleanly on component unmount and user logout (`socket.close(1000)` / `abortController.abort()`).",
        "Simulate server disconnects, DevTools Offline toggles, and 50 msgs/sec bursts to verify smooth recovery and UI responsiveness."
      ]
    }
  ],
  "rules": [
    "Backoff Formula: `delay = Math.min(30000, 1000 * 2 ** attempt) * (0.5 + Math.random() * 0.5)` prevents synchronized client reconnect spikes.",
    "Frame Batching Rule: never call `setState` synchronously on every WebSocket message if burst rate can exceed 15 messages/second.",
    "Resync Rule: on every reconnect after a disconnect > 0s, invalidate stale REST/Query snapshots or pass `Last-Event-ID`."
  ],
  "pitfalls": [
    "Putting bearer JWTs in `wss://api.example.com?token=...`, which leaks credentials into server access logs and proxy histories.",
    "Opening a new WebSocket inside a component `useEffect` that re-runs on prop changes without closing the previous connection, creating duplicate listeners.",
    "Assuming WebSocket `close` events always fire immediately on silent Wi-Fi drops without implementing application-level ping/pong heartbeat timeouts."
  ],
  "checklist": [
    "Resilient SSE or WebSocket client manager with connection state machine.",
    "Exponential backoff + jitter reconnect and `online`/`offline` listeners.",
    "Idempotent message handler with sequence-gap resync and rAF/interval batching.",
    "Verified clean teardown on unmount/logout and burst-load stability."
  ]
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}

#!/usr/bin/env python3
"""Python runner and input validator for web-realtime-websocket-sse-ui."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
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
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())

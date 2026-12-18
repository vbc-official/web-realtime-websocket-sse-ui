#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="024"
SKILL_SLUG="web-realtime-websocket-sse-ui"
REPO_URL="https://github.com/vbc-official/web-realtime-websocket-sse-ui.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Transport & Protocol" "SSE (`EventSource` / `fetch` streaming) or WebSocket (`wss://`), plus auth mechanism (cookies vs. short-lived ticket)."
  printf '  - %s: %s\n' "Event Schema & Rate" "Message types, sequence/version fields, and expected peak messages per second."
  printf '  - %s: %s\n' "UI State Integration" "Whether events patch TanStack Query cache, append to a virtualized log, or update Zustand state."
  printf '  - %s: %s\n' "Connection Lifecycle Rules" "Behavior on tab backgrounding, network offline/online events, and logout."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Resilient SSE or WebSocket client manager with connection state machine."
  printf '%s\n' "2. [ ] Exponential backoff + jitter reconnect and `online`/`offline` listeners."
  printf '%s\n' "3. [ ] Idempotent message handler with sequence-gap resync and rAF/interval batching."
  printf '%s\n' "4. [ ] Verified clean teardown on unmount/logout and burst-load stability."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Select Transport and Authenticate Safely"
  printf '   - %s\n' "Choose SSE for server-push streams or WebSockets for bidirectional channels; authenticate via `HttpOnly` cookies or a short-lived one-time WS ticket (never put long-lived JWTs in WS query strings)."
  printf '   - %s\n' "Expose explicit connection status (`connecting`, `open`, `reconnecting`, `offline`, `closed`) to the UI."
  printf '%s\n' "2. Build Reconnection with Exponential Backoff + Jitter"
  printf '   - %s\n' "Implement bounded exponential backoff (`min(maxDelay, baseDelay * 2^attempt) + randomJitter`) and reset attempt count only after a healthy open/heartbeat."
  printf '   - %s\n' "Listen to `window` `online`/`offline` events to pause retries while offline and reconnect immediately when network returns."
  printf '%s\n' "3. Ensure Idempotency, Ordering, and Gap Recovery"
  printf '   - %s\n' "Track `lastEventId` / sequence numbers; drop duplicate/out-of-order stale events and trigger a REST/Query invalidation resync if a sequence gap is detected."
  printf '   - %s\n' "Validate incoming JSON payloads safely (`try/catch` + schema check) so malformed frames never crash the stream loop."
  printf '%s\n' "4. Throttle and Batch High-Frequency UI Commits"
  printf '   - %s\n' "Buffer rapid bursts in a mutable queue and flush once per `requestAnimationFrame` (or every 100ms) into Zustand or `queryClient.setQueryData`."
  printf '   - %s\n' "Cap in-memory stream logs to a fixed window to prevent unbounded memory growth."
  printf '%s\n' "5. Verify Clean Teardown and Network Chaos Resilience"
  printf '   - %s\n' "Close sockets/streams cleanly on component unmount and user logout (`socket.close(1000)` / `abortController.abort()`)."
  printf '   - %s\n' "Simulate server disconnects, DevTools Offline toggles, and 50 msgs/sec bursts to verify smooth recovery and UI responsiveness."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "Backoff Formula: `delay = Math.min(30000, 1000 * 2 ** attempt) * (0.5 + Math.random() * 0.5)` prevents synchronized client reconnect spikes."
  printf '  * %s\n' "Frame Batching Rule: never call `setState` synchronously on every WebSocket message if burst rate can exceed 15 messages/second."
  printf '  * %s\n' "Resync Rule: on every reconnect after a disconnect > 0s, invalidate stale REST/Query snapshots or pass `Last-Event-ID`."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac

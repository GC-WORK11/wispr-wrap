#!/bin/sh
# run-composer-ui.sh — regression harness for the composer surface: pairing
# truth, empty-send refusal, textarea growth, honest error surfacing, toast
# wrapping. Drives the REAL daemon + REAL composer in headless Chrome.
#
#   1. real server/wfd.py on a local port with a temp HOME (real pairing key)
#      and injection tools deliberately absent — the send path's honest 503
#      is part of what the harness verifies
#   2. a tiny result collector on port+1 (the real daemon has no test seams)
#   3. headless Chrome runs /composertest.html, which iframes the composer
#
# Needs: python3, google-chrome (or chromium). No node, no deps.
# Usage: tests/run-composer-ui.sh [port]   exit 0 = pass
set -u
cd "$(dirname "$0")/.."
PORT="${1:-8753}"
RESULT="${TMPDIR:-/tmp}/wf-composer-result.json"
PROFILE="${TMPDIR:-/tmp}/wf-chrome-composer-$PORT"
T="${WF_UI_TIMEOUT:-90}"
rm -f "$RESULT"
CHROME_BIN="$(command -v google-chrome || command -v chromium || command -v chromium-browser || true)"
[ -n "$CHROME_BIN" ] || { echo "no chrome/chromium found"; exit 2; }

pkill -f "user-data-dir=$PROFILE" 2>/dev/null
rm -rf "$PROFILE"

# the harness page must be served by the daemon: borrow web/ for the run
cp tests/composertest.html web/composertest.html

TMPHOME="$(mktemp -d)"
PY="$(command -v python3)"
# injection tools deliberately unfindable: sends must degrade honestly.
# the python binary is resolved FIRST — POSIX shells apply the assignment
# before lookup, so PATH=/nonexistent python3 finds nothing at all.
HOME="$TMPHOME" WF_PORT="$PORT" PATH=/nonexistent "$PY" server/wfd.py >/tmp/wf-composer-daemon.log 2>&1 &
DAEMON=$!

# result collector: accepts text/plain posts, writes the body to $RESULT
RCPORT=$((PORT + 1))
WF_RESULT_FILE="$RESULT" python3 - "$RCPORT" >/tmp/wf-composer-rc.log 2>&1 <<'PY' &
import os, sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
class H(BaseHTTPRequestHandler):
    def do_POST(self):
        n = int(self.headers.get("Content-Length", 0))
        body = self.rfile.read(n)
        with open(os.environ["WF_RESULT_FILE"], "wb") as f:
            f.write(body)
        self.send_response(200)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Content-Length", "2")
        self.end_headers()
        self.wfile.write(b"ok")
    def do_OPTIONS(self):
        self.send_response(204)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "content-type")
        self.end_headers()
    def log_message(self, *a): pass
ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
PY
RC=$!
CPID=""
cleanup() {
  for p in "$DAEMON" "$RC" "$CPID"; do [ -n "$p" ] && kill "$p" 2>/dev/null; done
  rm -rf "$PROFILE" "$TMPHOME"
  rm -f web/composertest.html
}
trap cleanup EXIT

i=0; while [ $i -lt 80 ]; do
  curl -sf "http://127.0.0.1:$PORT/health" >/dev/null 2>&1 && break
  i=$((i+1)); sleep 0.25
done
curl -sf "http://127.0.0.1:$PORT/health" >/dev/null || { echo "daemon never came up"; cat /tmp/wf-composer-daemon.log; exit 1; }

# the pairing key the daemon generated — same path the CLI reads
KEY="$(cat "$TMPHOME/.config/wf/key" 2>/dev/null || true)"
[ -n "$KEY" ] || { echo "no pairing key generated"; exit 1; }

timeout "$T" "$CHROME_BIN" --headless=new --no-sandbox --no-first-run \
  --user-data-dir="$PROFILE" \
  --autoplay-policy=no-user-gesture-required \
  "http://127.0.0.1:$PORT/composertest.html?k=$KEY&rc=http://127.0.0.1:$RCPORT/collect" \
  >/tmp/wf-chrome-composer.log 2>&1 &
CPID=$!

i=0; while [ $i -lt $((T * 10)) ]; do [ -f "$RESULT" ] && break; i=$((i+1)); sleep 0.1; done
kill "$CPID" 2>/dev/null; CPID=""
[ -f "$RESULT" ] || { echo "FAIL: no result posted"; tail -20 /tmp/wf-chrome-composer.log; exit 1; }
python3 - "$RESULT" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
for s in r.get("steps", []):
    print("  ·", s)
if r.get("errs"):
    print("  errors:", *r["errs"], sep="\n    ")
sys.exit(0 if r.get("pass") else 1)
PY
rc=$?
[ $rc -eq 0 ] && echo "COMPOSER PASS" || echo "COMPOSER FAIL"
exit $rc

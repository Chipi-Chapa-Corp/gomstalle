#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

SCENARIO_SECONDS="${GOMSTALLE_E2E_SECONDS:-16}"
STARTUP_SECONDS="${GOMSTALLE_E2E_STARTUP_SECONDS:-45}"
CAPTURE_FPS="${GOMSTALLE_E2E_FPS:-12}"
ATTEMPTS="${GOMSTALLE_E2E_ATTEMPTS:-3}"
OUTPUT_DIR="${GOMSTALLE_E2E_DIR:-$ROOT/.ci/e2e}"
GODOT_BIN="${GODOT_BIN:-$ROOT/third_party/godotsteam/godotsteam}"
mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR="$(cd "$OUTPUT_DIR" && pwd)"

if [ "${USE_STEAMGODOT:-1}" != 0 ]; then
  ./scripts/setup_godot_steam.sh
fi

RUNNER=("$GODOT_BIN")
if [ -n "${GODOT_RUNNER:-}" ]; then
  read -r -a RUNNER <<< "$GODOT_RUNNER"
  RUNNER+=("$GODOT_BIN")
fi
export LD_LIBRARY_PATH="$ROOT/third_party/godotsteam:${LD_LIBRARY_PATH:-}"
export GOMSTALLE_LOCAL_LOOPBACK=1 GOMSTALLE_E2E_FPS="$CAPTURE_FPS"

"${RUNNER[@]}" --dev --headless --path "$ROOT" --import

host_pid=""
client_pid=""
cleanup() {
  local pid elapsed
  if [ -n "${GOMSTALLE_E2E_STOP:-}" ] && [ -n "$host_pid" ]; then
    touch "$GOMSTALLE_E2E_STOP" || true
  fi
  for pid in "$client_pid" "$host_pid"; do
    if [ -n "$pid" ]; then
      for ((elapsed=0; elapsed<15; elapsed++)); do
        kill -0 "$pid" 2>/dev/null || break
        if [ "$elapsed" = 5 ]; then kill "$pid" 2>/dev/null || true; fi
        sleep 0.2
      done
      if kill -0 "$pid" 2>/dev/null; then kill -KILL "$pid" 2>/dev/null || true; fi
      wait "$pid" 2>/dev/null || true
    fi
  done
  client_pid=""
  host_pid=""
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

launch() {
  local label="$1"
  shift
  GOMSTALLE_E2E_READY="$attempt_dir/$label.ready" \
    GOMSTALLE_CAPTURE_DIR="$attempt_dir/$label" \
    GOMSTALLE_E2E_RESULT="$attempt_dir/$label.json" \
    "${RUNNER[@]}" --path "$ROOT" --dev --log-file "$attempt_dir/$label-engine.log" --e2e --capture --label "$label" "$@" >"$attempt_dir/$label.log" 2>&1 &
  launched_pid=$!
}

run_attempt() {
  attempt_dir="$(mktemp -d "$OUTPUT_DIR/attempt.XXXXXX")" || return 1
  export GOMSTALLE_E2E_STOP="$attempt_dir/stop"
  export GOMSTALLE_E2E_JOINED="$attempt_dir/CLIENT.joined"
  export GOMSTALLE_LOCAL_PORT=$(( RANDOM % 10000 + 20000 ))
  echo "Testing port $GOMSTALLE_LOCAL_PORT in $attempt_dir"
  launch HOST --host
  host_pid=$launched_pid
  local elapsed
  for ((elapsed=0; elapsed<STARTUP_SECONDS; elapsed++)); do
    if [ -s "$attempt_dir/HOST.ready" ]; then break; fi
    kill -0 "$host_pid" 2>/dev/null || return 1
    sleep 1
  done
  if [ ! -s "$attempt_dir/HOST.ready" ]; then
    echo "Host did not open a local lobby"
    return 1
  fi
  launch CLIENT +connect_lobby 1
  client_pid=$launched_pid
  for ((elapsed=0; elapsed<STARTUP_SECONDS; elapsed++)); do
    if [ -s "$attempt_dir/CLIENT.ready" ]; then break; fi
    kill -0 "$host_pid" 2>/dev/null || return 1
    kill -0 "$client_pid" 2>/dev/null || return 1
    sleep 1
  done
  if [ ! -s "$attempt_dir/CLIENT.ready" ]; then
    echo "Guest did not reach the match"
    return 1
  fi
  for ((elapsed=0; elapsed<SCENARIO_SECONDS; elapsed++)); do
    if [ -s "$attempt_dir/HOST.json" ] && [ -s "$attempt_dir/CLIENT.json" ]; then break; fi
    kill -0 "$host_pid" 2>/dev/null || return 1
    kill -0 "$client_pid" 2>/dev/null || return 1
    sleep 1
  done
  touch "$GOMSTALLE_E2E_STOP"
  for ((elapsed=0; elapsed<5; elapsed++)); do
    if ! kill -0 "$host_pid" 2>/dev/null && ! kill -0 "$client_pid" 2>/dev/null; then break; fi
    sleep 1
  done
  kill -0 "$host_pid" 2>/dev/null && return 1
  kill -0 "$client_pid" 2>/dev/null && return 1
  wait "$client_pid" || return 1
  client_pid=""
  wait "$host_pid" || return 1
  host_pid=""
  [ -s "$attempt_dir/HOST.json" ] && [ -s "$attempt_dir/CLIENT.json" ] || return 1
  ! grep -E 'ERROR:|SCRIPT ERROR:' "$attempt_dir"/*.log
}

success=0
for ((attempt=1; attempt<=ATTEMPTS; attempt++)); do
  if run_attempt; then
    success=1
    break
  fi
  cleanup
  tail -n 16 "$attempt_dir"/*.log || true
done
if [ "$success" -ne 1 ]; then
  echo "FAIL: the guest's Sunstone charge did not replicate"
  exit 1
fi

python3 - "$attempt_dir" <<'PY'
import json
import math
import sys
from pathlib import Path

directory = Path(sys.argv[1])
reports = []
for label, role in (("HOST", "knight"), ("CLIENT", "gnome")):
    result = json.loads((directory / (label + ".json")).read_text())
    print(result)
    assert result["label"] == label and result["role"] == role
    assert result["player_count"] == 2 and result["game_started"]
    assert result["stone"] == 1 and 0.1 <= result["progress"] < 1.0
    reports.append(result)
assert math.isclose(reports[0]["progress"], reports[1]["progress"], abs_tol=0.0001)
PY

encoder=libx264
if ! ffmpeg -hide_banner -encoders 2>/dev/null | grep ' libx264 ' >/dev/null; then
  encoder=mpeg4
fi
ffmpeg -loglevel error -y \
  -framerate "$CAPTURE_FPS" -i "$attempt_dir/HOST/frame_%06d.png" \
  -framerate "$CAPTURE_FPS" -i "$attempt_dir/CLIENT/frame_%06d.png" \
  -filter_complex 'hstack=inputs=2:shortest=1' -c:v "$encoder" -threads 2 \
  -pix_fmt yuv420p "$OUTPUT_DIR/gomstalle-e2e.mp4"
echo "wrote $OUTPUT_DIR/gomstalle-e2e.mp4 (host | client)"

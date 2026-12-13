import argparse
import json
import os
from pathlib import Path
import shlex
from statistics import median
import subprocess

from run_e2e_tests import PROJECT_ROOT, available_port


def play(seed: int, players: int, role: str, traces: Path | None) -> dict:
    binary = Path(os.environ.get("GODOT_BIN", PROJECT_ROOT / "third_party/godotsteam/godotsteam"))
    command = shlex.split(os.environ.get("GODOT_RUNNER", "")) + [
        str(binary), "--path", str(PROJECT_ROOT), "--headless", "--dev", "--fixed-fps", "60", "--quit-after", "15000",
        "--script", "res://tests/scenarios/bot_round.gd",
    ]
    environment = os.environ | {
        "LD_LIBRARY_PATH": str(binary.parent) + os.pathsep + os.environ.get("LD_LIBRARY_PATH", ""),
        "GOMSTALLE_LOCAL_PORT": str(available_port()),
        "GOMSTALLE_BOT_ROLE": role,
        "GOMSTALLE_BOT_PLAYERS": str(players),
        "GOMSTALLE_BOT_SEED": str(seed),
    }
    if traces:
        environment["GOMSTALLE_BOT_TRACE"] = "1"
    process = subprocess.run(command, cwd=PROJECT_ROOT, env=environment, timeout=250,
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if traces:
        (traces / f"{role}-{players}-{seed}.log").write_text(process.stdout)
    lines = process.stdout.splitlines()
    errors = [line for line in lines if line.startswith(("ERROR:", "SCRIPT ERROR:"))]
    results = [json.loads(line.removeprefix("BOT_RESULT ")) for line in lines if line.startswith("BOT_RESULT ")]
    if process.returncode or errors or len(results) != 1:
        raise RuntimeError(f"Failed {role} players={players} seed={seed}\n" + "\n".join(errors[:5] + lines[-6:]))
    return results[0]


def main() -> None:
    parser = argparse.ArgumentParser(description="Play seeded castle matches at the engine's normal physics tick rate.")
    parser.add_argument("--seeds", nargs="+", type=int, default=[1, 2, 3])
    parser.add_argument("--players", nargs="+", choices=(4, 5, 6), type=int, default=[4, 5, 6])
    parser.add_argument("--role", choices=("ALL", "HUNTER", "HIDER"), default="ALL",
                        help="Play all bots, or test bots against an idle human in the selected role.")
    parser.add_argument("--traces", type=Path, help="Save per-second positions, targets and collision details.")
    args = parser.parse_args()
    if args.traces:
        args.traces.mkdir(parents=True, exist_ok=True)
    for players in args.players:
        matches = []
        for seed in args.seeds:
            result = play(seed, players, args.role, args.traces)
            print(json.dumps(result), flush=True)
            matches.append(result)
        print(json.dumps({
            "players": players, "matches": len(matches),
            "hider_wins": sum(match["escaped"] > 0 for match in matches),
            "timeouts": sum(match["timeout"] for match in matches),
            "median_seconds": median(match["duration_ms"] for match in matches) / 1000,
            "median_generation_ms": median(match["generation_usec"] for match in matches) / 1000,
            "max_stall_s": max(match["max_stall_s"] for match in matches),
            "mean_bot_us_per_tick": round(sum(match["bot_usec"] for match in matches)
                                          / sum(match["bot_ticks"] for match in matches), 2),
        }), flush=True)


if __name__ == "__main__":
    main()

import argparse
import json
import shutil
import subprocess
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import TypedDict
from urllib.parse import unquote, urlsplit

STATIC = Path(__file__).resolve().with_suffix("")
HISTORY = STATIC.parents[2] / "modeling"
IMAGES = {".webp", ".png", ".jpg", ".jpeg", ".gif", ".avif"}


class Step(TypedDict):
    name: str
    images: list[str]
    notes: str


def capture_order(root: Path) -> dict[Path, int]:
    if not shutil.which("git"):
        return {}
    log = subprocess.run(
        [
            "git",
            "log",
            "--reverse",
            "--format=",
            "--name-only",
            "-z",
            "--relative",
            "--diff-filter=A",
            "--no-renames",
            "--",
            "*/overview.png",
            "*/notes.txt",
        ],
        cwd=root,
        check=False,
        capture_output=True,
        text=True,
    )
    if log.returncode:
        return {}
    order: dict[Path, int] = {}
    for path in log.stdout.split("\0"):
        if path:
            order.setdefault((root / path).parent, len(order))
    return order


def catalog(root: Path) -> dict[str, list[Step]]:
    order = capture_order(root)
    models = {}
    for model in sorted(root.iterdir()):
        if not model.is_dir() or model.is_symlink():
            continue
        steps = []
        folders = sorted(model.iterdir(), key=lambda path: (order.get(path, len(order)), path.name))
        for folder in folders:
            if not folder.is_dir() or folder.is_symlink():
                continue
            images = [
                path.relative_to(folder).as_posix()
                for path in sorted(folder.rglob("*"))
                if path.suffix.lower() in IMAGES and path.is_file() and not path.is_symlink()
            ]
            notes = folder / ("sources.txt" if folder.name == "references" else "notes.txt")
            text = (
                notes.read_text(encoding="utf-8")
                if notes.is_file() and not notes.is_symlink()
                else ""
            )
            if images or text:
                steps.append(Step(name=folder.name, images=images, notes=text))
        if steps:
            models[model.name] = steps
    return models


class Gallery(SimpleHTTPRequestHandler):
    def do_GET(self) -> None:
        path = urlsplit(self.path).path
        if path == "/catalog.json":
            data = json.dumps(catalog(HISTORY)).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
        else:
            super().do_GET()

    def translate_path(self, path: str) -> str:
        route = unquote(urlsplit(path).path)
        if route == "/":
            return str(STATIC / "index.html")
        if route in ("/gallery.css", "/gallery.js"):
            return str(STATIC / route[1:])
        if route.startswith("/images/"):
            image = (HISTORY / route.removeprefix("/images/")).resolve()
            if image.is_relative_to(HISTORY) and image.suffix.lower() in IMAGES and image.is_file():
                return str(image)
        return ""


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Browse local modeling history")
    parser.add_argument("--port", type=int, default=8765)
    with ThreadingHTTPServer(("127.0.0.1", parser.parse_args().port), Gallery) as server:
        print(f"Model gallery at http://127.0.0.1:{server.server_port}/", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass

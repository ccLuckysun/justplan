#!/usr/bin/env python3
"""Render the light Orca Bot mock UI into looping bilingual GIFs."""

from __future__ import annotations

import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HTML = Path(__file__).with_name("orca-bot-demo.html")
CHROME = Path("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
FFMPEG = Path(shutil.which("ffmpeg") or "/opt/homebrew/bin/ffmpeg")
FPS = 2
FRAME_COUNT = 60
WIDTH = 1200
HEIGHT = 720
OUTPUTS = {"zh": ROOT / "assets" / "orca-bot-demo.gif", "en": ROOT / "assets" / "orca-bot-demo.en.gif"}


def run(command: list[str]) -> None:
    subprocess.run(command, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def render_language(language: str, output: Path, root: Path) -> None:
    with tempfile.TemporaryDirectory(prefix=f"orca-bot-demo-{language}-") as temp_dir:
        frames = Path(temp_dir)
        for index in range(FRAME_COUNT):
            screenshot = frames / f"frame-{index:03d}.png"
            url = f"{HTML.as_uri()}?lang={language}&f={index}"
            run([
                str(CHROME),
                "--headless=new",
                "--disable-gpu",
                "--hide-scrollbars",
                "--no-sandbox",
                "--force-device-scale-factor=1",
                f"--window-size={WIDTH},{HEIGHT}",
                "--run-all-compositor-stages-before-draw",
                f"--screenshot={screenshot}",
                url,
            ])
        palette = frames / "palette.png"
        run([
            str(FFMPEG), "-y", "-framerate", str(FPS),
            "-i", str(frames / "frame-%03d.png"),
            "-vf", f"fps={FPS},scale={WIDTH}:{HEIGHT}:flags=lanczos,palettegen=max_colors=128:stats_mode=diff",
            str(palette),
        ])
        run([
            str(FFMPEG), "-y", "-framerate", str(FPS),
            "-i", str(frames / "frame-%03d.png"), "-i", str(palette),
            "-lavfi", f"fps={FPS},scale={WIDTH}:{HEIGHT}:flags=lanczos[x];[x][1:v]paletteuse=dither=sierra2_4a",
            "-loop", "0", str(output),
        ])
    print(f"wrote {output} ({output.stat().st_size} bytes)")


def main() -> None:
    if not HTML.is_file():
        raise SystemExit(f"missing source: {HTML}")
    if not CHROME.is_file():
        raise SystemExit(f"Chrome not found: {CHROME}")
    if not FFMPEG.is_file():
        raise SystemExit(f"ffmpeg not found: {FFMPEG}")
    for language, output in OUTPUTS.items():
        render_language(language, output, ROOT)


if __name__ == "__main__":
    main()

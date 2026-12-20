#!/usr/bin/env python3
"""Render the terminal-demo HTML into an optimized looping GIF."""

from __future__ import annotations

import shutil
import subprocess
import tempfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
HTML = Path(__file__).with_name("demo-frame.html")
OUTPUT = ROOT / "assets" / "demo.gif"
CHROME = Path("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
FFMPEG = shutil.which("ffmpeg") or "/opt/homebrew/bin/ffmpeg"
FPS = 2
FRAME_COUNT = 60  # 5 scenes × 12 frames, 30 seconds at 2 fps.
WIDTH = 1100
HEIGHT = 620


def run(command: list[str]) -> None:
    subprocess.run(command, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def main() -> None:
    if not CHROME.exists():
        raise SystemExit(f"Chrome not found at {CHROME}")
    if not Path(FFMPEG).exists():
        raise SystemExit(f"ffmpeg not found at {FFMPEG}")

    with tempfile.TemporaryDirectory(prefix="justplan-demo-frames-") as temp_dir:
        frames = Path(temp_dir)
        for index in range(FRAME_COUNT):
            output = frames / f"frame-{index:03d}.png"
            run([
                str(CHROME),
                "--headless=new",
                "--disable-gpu",
                "--hide-scrollbars",
                "--no-sandbox",
                "--force-device-scale-factor=1",
                f"--window-size={WIDTH},{HEIGHT}",
                "--run-all-compositor-stages-before-draw",
                f"--screenshot={output}",
                f"file://{HTML}?f={index}",
            ])

        palette = frames / "palette.png"
        run([
            FFMPEG,
            "-y",
            "-framerate", str(FPS),
            "-i", str(frames / "frame-%03d.png"),
            "-vf", f"fps={FPS},scale={WIDTH}:{HEIGHT}:flags=lanczos,palettegen=max_colors=128:stats_mode=diff",
            str(palette),
        ])
        run([
            FFMPEG,
            "-y",
            "-framerate", str(FPS),
            "-i", str(frames / "frame-%03d.png"),
            "-i", str(palette),
            "-lavfi", f"fps={FPS},scale={WIDTH}:{HEIGHT}:flags=lanczos[x];[x][1:v]paletteuse=dither=sierra2_4a",
            "-loop", "0",
            str(OUTPUT),
        ])


if __name__ == "__main__":
    main()

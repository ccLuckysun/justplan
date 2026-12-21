#!/usr/bin/env python3
"""Render the light Orca Bot mock UI into looping bilingual GIFs.

Chrome is kept alive for the whole render. Each frame is captured through the
Chrome DevTools Protocol so rendering does not repeatedly launch GUI processes.
"""

from __future__ import annotations

import base64
import json
import os
import shutil
import socket
import struct
import subprocess
import tempfile
import time
from pathlib import Path
from urllib.error import URLError
from urllib.parse import urlsplit
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parents[2]
HTML = Path(__file__).with_name("orca-bot-demo.html")
CHROME = Path("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
FFMPEG = Path(shutil.which("ffmpeg") or "/opt/homebrew/bin/ffmpeg")
FPS = 2
FRAME_COUNT = 72
WIDTH = 1200
HEIGHT = 720
OUTPUTS = {
    "zh": ROOT / "assets" / "orca-bot-demo.gif",
    "en": ROOT / "assets" / "orca-bot-demo.en.gif",
}


def run(command: list[str]) -> None:
    subprocess.run(command, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as probe:
        probe.bind(("127.0.0.1", 0))
        return int(probe.getsockname()[1])


def read_json(url: str) -> object:
    with urlopen(url, timeout=2) as response:
        return json.load(response)


def wait_for_target(port: int) -> dict[str, object]:
    endpoint = f"http://127.0.0.1:{port}/json/list"
    deadline = time.monotonic() + 15
    while time.monotonic() < deadline:
        try:
            targets = read_json(endpoint)
        except (OSError, URLError, ValueError):
            time.sleep(0.05)
            continue
        if isinstance(targets, list):
            for target in targets:
                if isinstance(target, dict) and target.get("type") == "page":
                    websocket_url = target.get("webSocketDebuggerUrl")
                    if isinstance(websocket_url, str) and websocket_url:
                        return target
        time.sleep(0.05)
    raise RuntimeError("Chrome DevTools target did not become available")


class DevToolsClient:
    """Small dependency-free WebSocket client for the CDP messages we need."""

    def __init__(self, websocket_url: str) -> None:
        parsed = urlsplit(websocket_url)
        if parsed.scheme != "ws" or not parsed.hostname or not parsed.port:
            raise ValueError(f"unsupported DevTools WebSocket URL: {websocket_url}")
        self.socket = socket.create_connection((parsed.hostname, parsed.port), timeout=15)
        self.socket.settimeout(15)
        key = base64.b64encode(os.urandom(16)).decode("ascii")
        request = (
            f"GET {parsed.path or '/'}{'?' + parsed.query if parsed.query else ''} HTTP/1.1\r\n"
            f"Host: {parsed.hostname}:{parsed.port}\r\n"
            "Upgrade: websocket\r\n"
            "Connection: Upgrade\r\n"
            f"Sec-WebSocket-Key: {key}\r\n"
            "Sec-WebSocket-Version: 13\r\n\r\n"
        ).encode("ascii")
        self.socket.sendall(request)
        response = self._read_until(b"\r\n\r\n")
        if not response.startswith(b"HTTP/1.1 101"):
            raise RuntimeError(f"DevTools WebSocket upgrade failed: {response[:120]!r}")
        self.next_id = 0

    def _read_until(self, marker: bytes) -> bytes:
        data = bytearray()
        while marker not in data:
            chunk = self.socket.recv(4096)
            if not chunk:
                raise RuntimeError("DevTools WebSocket closed during handshake")
            data.extend(chunk)
        return bytes(data)

    def _read_exact(self, count: int) -> bytes:
        data = bytearray()
        while len(data) < count:
            chunk = self.socket.recv(count - len(data))
            if not chunk:
                raise RuntimeError("DevTools WebSocket closed while reading a frame")
            data.extend(chunk)
        return bytes(data)

    def _send_frame(self, payload: bytes, opcode: int = 1) -> None:
        mask = os.urandom(4)
        length = len(payload)
        if length < 126:
            header = struct.pack("!BB", 0x80 | opcode, 0x80 | length)
        elif length <= 0xFFFF:
            header = struct.pack("!BBH", 0x80 | opcode, 0x80 | 126, length)
        else:
            header = struct.pack("!BBQ", 0x80 | opcode, 0x80 | 127, length)
        masked = bytes(value ^ mask[index % 4] for index, value in enumerate(payload))
        self.socket.sendall(header + mask + masked)

    def _read_frame(self) -> tuple[int, bytes, bool]:
        first, second = self._read_exact(2)
        opcode = first & 0x0F
        final = bool(first & 0x80)
        masked = bool(second & 0x80)
        length = second & 0x7F
        if length == 126:
            length = struct.unpack("!H", self._read_exact(2))[0]
        elif length == 127:
            length = struct.unpack("!Q", self._read_exact(8))[0]
        mask = self._read_exact(4) if masked else b""
        payload = self._read_exact(length)
        if masked:
            payload = bytes(value ^ mask[index % 4] for index, value in enumerate(payload))
        return opcode, payload, final

    def _read_message(self) -> dict[str, object]:
        fragments = bytearray()
        opcode = None
        while True:
            frame_opcode, payload, final = self._read_frame()
            if frame_opcode == 0x9:  # ping
                self._send_frame(payload, opcode=0xA)
                continue
            if frame_opcode == 0x8:
                raise RuntimeError("DevTools WebSocket closed")
            if frame_opcode in (0x1, 0x0):
                if opcode is None:
                    opcode = frame_opcode
                fragments.extend(payload)
                if final:
                    if opcode != 0x1:
                        raise RuntimeError("unexpected binary DevTools message")
                    return json.loads(fragments.decode("utf-8"))

    def call(self, method: str, params: dict[str, object] | None = None) -> dict[str, object]:
        self.next_id += 1
        request_id = self.next_id
        message = {"id": request_id, "method": method}
        if params:
            message["params"] = params
        self._send_frame(json.dumps(message, separators=(",", ":")).encode("utf-8"))
        while True:
            response = self._read_message()
            if response.get("id") != request_id:
                continue
            if "error" in response:
                raise RuntimeError(f"CDP {method} failed: {response['error']}")
            result = response.get("result", {})
            if not isinstance(result, dict):
                raise RuntimeError(f"CDP {method} returned an invalid result")
            return result

    def navigate(self, url: str) -> None:
        self.next_id += 1
        request_id = self.next_id
        message = {
            "id": request_id,
            "method": "Page.navigate",
            "params": {"url": url},
        }
        self._send_frame(json.dumps(message, separators=(",", ":")).encode("utf-8"))
        response_seen = False
        load_seen = False
        deadline = time.monotonic() + 15
        while not (response_seen and load_seen):
            if time.monotonic() > deadline:
                raise TimeoutError(f"timed out navigating to {url}")
            response = self._read_message()
            if response.get("id") == request_id:
                if "error" in response:
                    raise RuntimeError(f"CDP Page.navigate failed: {response['error']}")
                response_seen = True
            elif response.get("method") == "Page.loadEventFired":
                load_seen = True

    def capture_png(self) -> bytes:
        result = self.call(
            "Page.captureScreenshot",
            {"format": "png", "fromSurface": True, "captureBeyondViewport": False},
        )
        data = result.get("data")
        if not isinstance(data, str):
            raise RuntimeError("CDP screenshot response did not include image data")
        return base64.b64decode(data)

    def close(self) -> None:
        try:
            self._send_frame(b"", opcode=0x8)
        except OSError:
            pass
        self.socket.close()


class ChromeSession:
    """One headless Chrome process and one CDP page for every frame."""

    def __init__(self) -> None:
        self.profile = tempfile.TemporaryDirectory(prefix="orca-bot-chrome-profile-")
        self.port = free_port()
        self.process = subprocess.Popen(
            [
                str(CHROME),
                "--headless=new",
                "--disable-gpu",
                "--hide-scrollbars",
                "--no-sandbox",
                "--disable-dev-shm-usage",
                "--allow-file-access-from-files",
                f"--user-data-dir={self.profile.name}",
                "--remote-debugging-address=127.0.0.1",
                f"--remote-debugging-port={self.port}",
                "--force-device-scale-factor=1",
                f"--window-size={WIDTH},{HEIGHT}",
                "about:blank",
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        try:
            target = wait_for_target(self.port)
            websocket_url = target.get("webSocketDebuggerUrl")
            if not isinstance(websocket_url, str):
                raise RuntimeError("Chrome target did not expose a WebSocket URL")
            self.client = DevToolsClient(websocket_url)
            self.client.call("Page.enable")
            self.client.call("Runtime.enable")
            self.client.call(
                "Emulation.setDeviceMetricsOverride",
                {
                    "width": WIDTH,
                    "height": HEIGHT,
                    "deviceScaleFactor": 1,
                    "mobile": False,
                },
            )
        except Exception:
            self.close()
            raise

    def screenshot(self, url: str) -> bytes:
        self.client.navigate(url)
        return self.client.capture_png()

    def close(self) -> None:
        client = getattr(self, "client", None)
        if client is not None:
            client.close()
        process = getattr(self, "process", None)
        if process is not None and process.poll() is None:
            process.terminate()
            try:
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait(timeout=5)
        profile = getattr(self, "profile", None)
        if profile is not None:
            profile.cleanup()

    def __enter__(self) -> "ChromeSession":
        return self

    def __exit__(self, exc_type: object, exc: object, traceback: object) -> None:
        self.close()


def encode_gif(frames: Path, output: Path) -> None:
    palette = frames / "palette.png"
    run(
        [
            str(FFMPEG),
            "-y",
            "-framerate",
            str(FPS),
            "-i",
            str(frames / "frame-%03d.png"),
            "-vf",
            f"fps={FPS},scale={WIDTH}:{HEIGHT}:flags=lanczos,palettegen=max_colors=256:stats_mode=full",
            str(palette),
        ]
    )
    run(
        [
            str(FFMPEG),
            "-y",
            "-framerate",
            str(FPS),
            "-i",
            str(frames / "frame-%03d.png"),
            "-i",
            str(palette),
            "-lavfi",
            f"fps={FPS},scale={WIDTH}:{HEIGHT}:flags=lanczos[x];[x][1:v]paletteuse=dither=sierra2_4a",
            "-loop",
            "0",
            str(output),
        ]
    )


def render_language(language: str, output: Path, chrome: ChromeSession, root: Path) -> None:
    with tempfile.TemporaryDirectory(prefix=f"orca-bot-demo-{language}-") as temp_dir:
        frames = Path(temp_dir)
        for index in range(FRAME_COUNT):
            screenshot = frames / f"frame-{index:03d}.png"
            url = f"{HTML.as_uri()}?lang={language}&f={index}"
            screenshot.write_bytes(chrome.screenshot(url))
        encode_gif(frames, output)
    print(f"wrote {output} ({output.stat().st_size} bytes)")


def main() -> None:
    if not HTML.is_file():
        raise SystemExit(f"missing source: {HTML}")
    if not CHROME.is_file():
        raise SystemExit(f"Chrome not found: {CHROME}")
    if not FFMPEG.is_file():
        raise SystemExit(f"ffmpeg not found: {FFMPEG}")
    with ChromeSession() as chrome:
        for language, output in OUTPUTS.items():
            render_language(language, output, chrome, ROOT)


if __name__ == "__main__":
    main()

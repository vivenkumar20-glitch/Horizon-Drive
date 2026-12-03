"""Run against an exported Web build on loopback, using installed Chromium."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import os
import threading

from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parents[1]
server = ThreadingHTTPServer(("127.0.0.1", 0), partial(SimpleHTTPRequestHandler, directory=root / "build/web"))
threading.Thread(target=server.serve_forever, daemon=True).start()
try:
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path=os.environ.get("CHROME", "/usr/bin/chromium"),
                                    args=["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
        page = browser.new_page(viewport={"width": 844, "height": 390}, is_mobile=True, has_touch=True)
        page.on("console", lambda msg: print(msg.text, flush=True))
        with page.expect_console_message(predicate=lambda msg: "HD_SMOKE_READY" in msg.text, timeout=60000):
            page.goto(f"http://127.0.0.1:{server.server_port}/")
        box = page.locator("canvas").bounding_box()
        with page.expect_console_message(predicate=lambda msg: "HD_INPUT_OK" in msg.text):
            page.touchscreen.tap(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
        page.screenshot(path=root / "build/browser-tap.png")
        print("Browser tap passed", browser.version)
        browser.close()
finally:
    server.shutdown()

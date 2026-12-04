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
        with page.expect_console_message(predicate=lambda msg: "HD_DRIVE_READY" in msg.text, timeout=60000):
            page.goto(f"http://127.0.0.1:{server.server_port}/")
        box = page.locator("canvas").bounding_box()
        cdp = page.context.new_cdp_session(page)
        # Godot fits its 800:450 viewport inside the canvas, including letterboxing.
        scale = min(box["width"] / 800, box["height"] / 450)
        x0 = box["x"] + (box["width"] - 800 * scale) / 2
        y0 = box["y"] + (box["height"] - 450 * scale) / 2

        def touch(x, finger, y=405):
            return {"x": x0 + x * scale, "y": y0 + y * scale, "id": finger}

        def dispatch(kind, points):
            cdp.send("Input.dispatchTouchEvent", {"type": kind, "touchPoints": points})

        def signal(name, timeout=45000):
            return page.expect_console_message(predicate=lambda msg: name == msg.text, timeout=timeout)

        def tap(x, y):
            dispatch("touchStart", [touch(x, 20, y)])
            dispatch("touchEnd", [])

        page.screenshot(path=root / "build/greenvale-spawn.png")
        with signal("HD_PAUSED"):
            tap(760, 64)
        with signal("HD_CREDITS"):
            tap(400, 277)
        with signal("HD_PAUSE_MENU"):
            tap(400, 312)
        with signal("HD_RESUMED"):
            tap(400, 187)
        with signal("HD_MOVING"):
            dispatch("touchStart", [touch(730, 1)])
        with signal("HD_STEERING"):
            dispatch("touchStart", [touch(730, 1), touch(155, 2)])
        dispatch("touchEnd", [])
        with signal("HD_STOPPED"):
            dispatch("touchStart", [touch(635, 3)])
        dispatch("touchEnd", [])
        with signal("HD_RAIL_APPROACH_FAR", timeout=90000):
            dispatch("touchStart", [touch(730, 4)])
        page.screenshot(path=root / "build/greenvale-rail-approach-far.png")
        with signal("HD_BEND_150M", timeout=90000):
            pass
        page.screenshot(path=root / "build/greenvale-drive.png")
        with signal("HD_RAIL_APPROACH_NEAR", timeout=90000):
            pass
        page.screenshot(path=root / "build/greenvale-rail-approach-near.png")
        with signal("HD_RAILS_248M", timeout=90000):
            pass
        page.screenshot(path=root / "build/greenvale-guardrails.png")
        with signal("HD_ARRIVED_500M", timeout=240000):
            pass
        dispatch("touchEnd", [])
        page.screenshot(path=root / "build/greenvale-arrival.png")
        with signal("HD_RESTARTED"):
            dispatch("touchStart", [touch(730, 5)])
        dispatch("touchEnd", [])
        page.screenshot(path=root / "build/greenvale-restart.png")
        with signal("HD_PAUSED"):
            tap(760, 64)
        with signal("HD_RESTARTED"):
            tap(400, 230)
        print("Pause, Credits, Resume, menu Restart, and 500 m touch drive passed")
        print("Landscape touch acceleration, steering and braking passed", browser.version)
        browser.close()
finally:
    server.shutdown()

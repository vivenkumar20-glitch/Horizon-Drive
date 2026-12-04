"""Run with an exported Web directory and a capture directory as arguments."""
import argparse
import base64
import json
import os
import statistics
import threading
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

from playwright.sync_api import sync_playwright


def inspect(source, destination, stations):
    destination.mkdir(parents=True, exist_ok=True)
    server = ThreadingHTTPServer(("127.0.0.1", 0), partial(SimpleHTTPRequestHandler, directory=source))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        with sync_playwright() as playwright:
            browser = playwright.chromium.launch(
                executable_path=os.environ.get("CHROME", "/usr/bin/chromium"),
                args=["--use-angle=swiftshader", "--enable-unsafe-swiftshader"],
            )
            page = browser.new_page(viewport={"width": 844, "height": 390}, device_scale_factor=2,
                                    is_mobile=True, has_touch=True)
            cdp = page.context.new_cdp_session(page)
            failures = []
            page.on("pageerror", lambda exc: failures.append(str(exc)))
            page.on("console", lambda msg: failures.append(msg.text) if msg.type == "error" else None)
            script = Path(__file__).with_suffix(".gd.in").read_text().replace("QA_STATIONS", str(stations))
            html = (source / "index.html").read_text()
            hook = "engine.startGame({"
            assert hook in html
            html = html.replace(hook, f'engine.preloadFile(new TextEncoder().encode({json.dumps(script)}), "/inspect.gd");\n'
                                + hook + '\n args: ["--script", "/inspect.gd"],')
            page.route("**/index.html", lambda route: route.fulfill(body=html, content_type="text/html"))
            page.goto(f"http://127.0.0.1:{server.server_port}/index.html")
            for station in stations:
                page.wait_for_function(f"window.station === {station}", polling=100, timeout=120000)
                assert page.evaluate("window.renderScale === 1 && devicePixelRatio === 2")
                capture = cdp.send("Page.captureScreenshot", {"format": "jpeg", "quality": 94})
                (destination / f"{station:03}.jpg").write_bytes(base64.b64decode(capture["data"]))
                if station == 62:
                    intervals = page.evaluate("""async () => {
                        const times = [];
                        for (let i = 0; i < 29; i++)
                            times.push(await new Promise(requestAnimationFrame));
                        return times.slice(5).map((t, i) => t - times[i + 4]);
                    }""")
                    result = {"browser": browser.version, "interval_ms": intervals,
                              "median_ms": statistics.median(intervals), "p95_ms": sorted(intervals)[22]}
                    (destination / "timing.json").write_text(json.dumps(result, indent=2))
                page.evaluate(f"window.advance = {station}")
            assert not failures, failures
            browser.close()
    finally:
        server.shutdown()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("web", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--stations", type=int, nargs="+", default=[0, 28, 32, 62, 126])
    args = parser.parse_args()
    inspect(args.web.resolve(), args.output.resolve(), args.stations)

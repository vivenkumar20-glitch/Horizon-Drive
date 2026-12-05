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
        with signal("HD_GRAPHICS_SMOOTH"):
            tap(400, 321)
        with signal("HD_GRAPHICS_FULL"):
            tap(400, 321)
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
        with signal("HD_RAIL_GATE_APPROACH", timeout=90000):
            dispatch("touchStart", [touch(730, 4)])
        page.screenshot(path=root / "build/greenvale-drive.png")
        with signal("HD_RAILS_248M", timeout=90000):
            pass
        page.screenshot(path=root / "build/greenvale-guardrails.png")
        with signal("HD_RAIL_FINISH_APPROACH", timeout=180000):
            pass
        page.screenshot(path=root / "build/greenvale-rails-near-finish.png")
        with signal("HD_ARRIVED_500M", timeout=90000):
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
        page.close()

        def render_probe(profile, station=258, timed=True):
            probe = browser.new_page(viewport={"width": 844, "height": 390},
                                     device_scale_factor=2, is_mobile=True, has_touch=True)
            probe.add_init_script("""window.hdSamples = []; window.hdCollect = false;
              let last = 0; function frame(t) {
                if (last && window.hdCollect) window.hdSamples.push(t - last);
                last = t; requestAnimationFrame(frame);
              } requestAnimationFrame(frame);""")
            url = f"http://127.0.0.1:{server.server_port}/"
            def inject_profile(route):
                response = route.fetch()
                html = response.text()
                needle = '"args":[]'
                assert html.count(needle) == 1
                args = ["--", f"--art-station={station}"]
                if profile == "baseline":
                    args.append("--late-copse-baseline")
                html = html.replace(needle, '"args":' + json.dumps(args))
                route.fulfill(response=response, body=html)
            probe.route(url, inject_profile)
            with probe.expect_console_message(predicate=lambda m: m.text.startswith("HD_ART_CAPTURE "), timeout=60000) as signal:
                probe.goto(url)
            metrics = json.loads(signal.value.text.removeprefix("HD_ART_CAPTURE "))
            metrics["canvas"] = probe.locator("canvas").evaluate("""el => {
                const css = el.getBoundingClientRect();
                return { backing: [el.width, el.height], css: [css.width, css.height],
                         dpr: window.devicePixelRatio };
            }""")
            metrics["browser_observed_ready_ms"] = probe.evaluate("performance.now()")
            assert metrics["preset"] == "Full resolution" and metrics["scale"] == 1.0, metrics
            assert metrics["vehicle_contact"] and metrics["vehicle_paint_tuned"], metrics
            assert metrics["daylight_contrast"], metrics
            assert metrics["directional_lighting"], metrics
            assert metrics["surface_detail"], metrics
            assert metrics["grounded_trees"], metrics
            assert metrics["late_copse"] == (profile == "optimized"), metrics
            assert metrics["field_wall_sections"] == 15, metrics
            def frame_sample():
                probe.evaluate("window.hdSamples = []; window.hdCollect = true")
                probe.wait_for_function("window.hdSamples.length >= 25", timeout=75000)
                samples = sorted(probe.evaluate("window.hdCollect = false; window.hdSamples.slice(1, 25)"))
                assert len(samples) == 24, (profile, len(samples))
                return {"frames": len(samples), "median_ms": round(samples[len(samples)//2], 2),
                        "p95_ms": round(samples[int(0.95 * (len(samples)-1))], 2),
                        "over_33ms_pct": round(100 * sum(s > 33.5 for s in samples) / len(samples), 1)}

            # A fixed station gives a matched visual check and isolates rendering.
            probe.wait_for_timeout(2400)
            parked = frame_sample() if timed else {}
            probe.screenshot(path=root / f"build/greenvale-composition-{station:03d}-{profile}.png")
            # Same fixed view, cropped in CSS pixels and saved at the original DPR.
            probe.screenshot(path=root / f"build/tree-ground-{station:03d}-{profile}-crop.png",
                             clip={"x": 455, "y": 95, "width": 310, "height": 115})
            if not timed:
                probe.close()
                return metrics
            # Also drive both variants starting at the same bend approach. This
            # exercises moving camera, minimap and vegetation updates on both.
            box = probe.locator("canvas").bounding_box()
            s = min(box["width"] / 800, box["height"] / 450)
            x = box["x"] + (box["width"] - 800 * s) / 2 + 730 * s
            y = box["y"] + (box["height"] - 450 * s) / 2 + 405 * s
            touch_monitor = probe.context.new_cdp_session(probe)
            with probe.expect_console_message(predicate=lambda m: m.text == "HD_MOVING", timeout=30000):
                touch_monitor.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": [{"x": x, "y": y, "id": 1}]})
            driving = frame_sample()
            touch_monitor.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
            probe.close()
            return {**metrics, **parked, "driving": driving}

        import json
        perf = {profile: render_probe(profile) for profile in ("baseline", "optimized")}
        # Repeat in reverse order to detect first/second-run heat or host bias.
        perf["reverse_order_258m"] = {profile: render_probe(profile) for profile in ("optimized", "baseline")}
        assert perf["baseline"]["scale"] == 1.0 and perf["optimized"]["scale"] == 1.0, perf
        for station in (269, 277, 303):
            perf[str(station)] = {profile: render_probe(profile, station, timed=False) for profile in ("baseline", "optimized")}
        assert perf["baseline"]["canvas"] == perf["optimized"]["canvas"], perf
        assert perf["baseline"]["viewport_texture"] == perf["optimized"]["viewport_texture"], perf
        assert perf["baseline"]["atlas"] == perf["optimized"]["atlas"], perf
        (root / "build/greenvale-frame-pacing.json").write_text(json.dumps(perf, indent=2) + "\n")
        print("Greenvale matched late-bend tree grounding, full-resolution SwiftShader frame timings (not a real-phone benchmark)", perf)
        browser.close()
finally:
    server.shutdown()


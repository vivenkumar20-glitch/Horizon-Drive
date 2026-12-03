# Phone runbook

1. Open the intended repository, `vivenkumar20-glitch/Horizon-Drive`, in your phone browser. Review the bootstrap PR and its **Checks** tab. The standard Linux runner builds both formats in one job. No development app or APK installation is needed.
2. After the workflow is on the default branch, use **Actions → Greenvale verification → Run workflow**. Leave **Deploy** unchecked for verification. Open the completed run and its **Greenvale-B01** artifact for the debug APK, Web folder, touchscreen capture, package metadata and SHA-256 list. Artifacts expire after one day. Never treat an artifact ZIP as a hosted preview.
3. For an owner-approved preview, configure Pages with GitHub Actions as its source in repository settings. Dispatch the workflow on reviewed **main** with **Deploy** checked. Open the URL on the successful **preview** job. Rotate to landscape, hold Drive, add a steering touch and brake to zero, then record the displayed distance, phone model, browser version and commit on the PR. An Actions run on a PR cannot deploy.
4. Review the results and record M1 approval explicitly on the PR before starting M2. If a check fails, open the first failing step and record its command, commit and log. To roll back a deployed preview, revert the change through a reviewed PR, then explicitly dispatch the previous working content on main.

## Reproduce on an x86-64 Linux cloud host

From the repository root run `tools/bootstrap.sh`, then `tools/check.sh`. Use Bash, Python 3.8+, curl, tar, unzip, GNU coreutils, a writable checkout and roughly 4 GiB of free space. The first command validates every cached archive and replaces the extracted binaries. The check uses an isolated Godot config, ephemeral local debug key and the built-in APK template. It performs no Gradle build. Signing the same source on a fresh runner produces a different APK hash. Use this debug key only for smoke tests.

The optional browser probe requires Chromium with SwiftShader and Python Playwright 1.62.0. Run `python3 tools/browser_smoke.py` with `CHROME` set to the browser executable. It serves just the Web export on loopback, emulates a landscape touch viewport, drives through arrival and restarts via a landscape touch viewport. Real phone acceptance remains separate.

Downloads are pinned in `tools/toolchain.lock.json`. Permit HTTPS to github.com, release-assets.githubusercontent.com and dl.google.com for bootstrap. GitHub Actions needs its normal artifact, cache and token endpoints. The browser harness installs Playwright via pypi.org and files.pythonhosted.org on CI. Keep transfers and Actions storage within included quotas. Only the editor archive is cached. No service runs continuously.

No billing, repository settings, assets, software license or release are provisioned by these scripts. Blender, FFmpeg and Git versions in the lock record the inspected authoring environment. They are unnecessary for a clean smoke export. SDK and Java downloads remain subject to their upstream terms.

The licensed glTF import needs Mesa OpenGL, Xvfb and xauth on the Linux build host. The first import uses a virtual display to serialize embedded textures. A second import verifies the headless path.
The editor also probes Vulkan support at startup. Install the Mesa software Vulkan driver on a GPU-free host. Game exports continue to use the Compatibility renderer.

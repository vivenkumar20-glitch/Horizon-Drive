#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD/.tools"
export JAVA_HOME="$root/jdk" ANDROID_HOME="$root/sdk"
export XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" XDG_CACHE_HOME="$root/cache"
export PATH="$JAVA_HOME/bin:$root/bin:$PATH"
mkdir -p build/{android,web} "$XDG_CONFIG_HOME/godot"
settings="$XDG_CONFIG_HOME/godot/editor_settings-4.4.tres"
cat >"$settings" <<EOF
[gd_resource type="EditorSettings" format=3]
[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$JAVA_HOME"
export/android/shutdown_adb_on_exit = false
EOF
godot --version
java -version
"$ANDROID_HOME/platform-tools/adb" version
run_editor() {
  local logfile="$1"
  shift
  "$@" 2>&1 | tee "$logfile"
  if grep -E '^(SCRIPT ERROR|ERROR):' "$logfile"; then
    return 1
  fi
}
# Godot 4.4 serializes embedded GLTF textures through the rendering backend.
run_editor build/texture-import.log xvfb-run -a godot --display-driver x11 --rendering-method mobile --rendering-driver vulkan --audio-driver Dummy --path game --import
run_editor build/import.log godot --headless --path game --import
timeout 30 godot --headless --path game -- --verify | tee build/smoke.log
grep -Fx HD_INPUT_OK build/smoke.log
run_editor build/web-export.log godot --headless --path game --export-release Web
test -s build/web/index.html && test -s build/web/index.wasm && test -s build/web/index.pck
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$root/debug.keystore"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android
if [[ ! -f "$GODOT_ANDROID_KEYSTORE_DEBUG_PATH" ]]; then
  keytool -genkeypair -keystore "$GODOT_ANDROID_KEYSTORE_DEBUG_PATH" -storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 30 -dname CN=Smoke
fi
run_editor build/android-export.log godot --headless --path game --export-debug Android
apk=build/android/horizon-debug.apk
bt="$ANDROID_HOME/build-tools/34.0.0"
"$bt/apksigner" verify --verbose "$apk"
"$bt/aapt" dump badging "$apk" > build/android/badging.txt
grep -F "package: name='org.horizondrive.smoke'" build/android/badging.txt
grep -Fx "native-code: 'arm64-v8a'" build/android/badging.txt
sha256sum build/web/* "$apk" | tee build/SHA256SUMS
wc -c "$apk"

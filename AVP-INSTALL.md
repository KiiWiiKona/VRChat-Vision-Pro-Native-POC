# Installing VRChat (Offline Testing Mode) on Apple Vision Pro

This project runs the Windows PC version of **VRChat** natively on Apple Vision Pro: your Mac ahead-of-time recompiles your own copy of the game for Apple silicon once, pre-compiles Metal shaders, and installs the app, and the headset then runs it standalone with no PC or streaming.

VRChat boots directly into `VRChat.exe` (SDK **Offline Testing Mode**, bypassing Easy Anti-Cheat). Your VRChat account login, profile, friends list, UI, PC avatars, and local PC-built `.vrcw` worlds all work; joining online/public multiplayer instances requires Windows kernel-mode EAC attestation and is unavailable on visionOS.

See [README.md](README.md) for architecture details, [AFTER-INSTALL.md](AFTER-INSTALL.md) for a full guide on getting and installing `.vrcw` worlds after setup, and [AGENTS.md](AGENTS.md) for developer notes.

## Requirements

- An Apple-silicon Mac with Xcode 26 and the visionOS SDK installed
- Apple Vision Pro in Developer Mode, paired with Xcode
- A **paid** Apple Developer account (required for Increased Memory Limit and Extended Virtual Addressing entitlements)
- Two PlayStation VR2 Sense controllers, paired and switched on before launching
- Your own Windows x64 copy of VRChat from Steam (Unity `2022.3.22f1` IL2CPP)
- `brew install xcodegen python mingw-w64` (`mingw-w64` is only needed for the Windows test binaries)

## Game files

You must supply your own VRChat PC install; this repository contains no game files, SDK binaries, or worlds. Point `VRCHAT_ASSET_ROOT` (and `SKYRIM_ASSET_ROOT="$VRCHAT_ASSET_ROOT"`) in `local/env.sh` at your Steam install folder (`VRChat/` containing `VRChat.exe` and `VRChat_Data/`).

## Build and install

From a checkout of this repository:

```sh
# 1. Create your private local/env.sh (fill in XROS_TEAM_ID, XROS_BUNDLE_PREFIX, VXRT_DEVICE_ID, VRCHAT_ASSET_ROOT)
mkdir -p local && cp local.example.sh local/env.sh
set -a && source local/env.sh && set +a

# 2. AOT-compile VRChat.exe and its 32 DLLs into 61 visionOS frameworks
python3 tools/skyrim_aot_pipeline.py \
  --config tools/vrchat_aot.json \
  --out build/private/vrchat/aot-xros \
  --target xros --build
ln -sfn "$PWD/build/private/vrchat/aot-xros/game_fw" \
  VXRuntime/build/xros-xrizer-fixture/game_fw

# 3. Build the signed visionOS app (foveated display quality 0.50, 2048 base width, pre-compiled shader cache)
make -C VXRuntime xros-app \
  XROS_SDK=xros \
  XROS_XRIZER_GAME=1 \
  XROS_GAME_FW="$PWD/build/private/vrchat/aot-xros/game_fw" \
  XROS_SHADER_SET="$PWD/build/private/vrchat/shadercache-xros" \
  XROS_REDIST_DIR="$PWD/build/private/vrchat/redist" \
  XROS_FIXTURE_BUNDLE_ID="${XROS_BUNDLE_PREFIX}.VRChat" \
  XROS_DISPLAY_NAME="VRChat" \
  XROS_DEFAULT_LAUNCH="-game vrchat -xrizer -immersive" \
  XROS_START_WINDOW=0 \
  XROS_EXTRA_APP_FLAGS="VXRT_FOVEATION_DEFAULT=1 VXRT_RENDER_QUALITY_DEFAULT=0.50 VXRT_BASE_RESOLUTION_DEFAULT=2048"

# 4. Verify codesign and install onto Apple Vision Pro
APP="VXRuntime/build/xros-xrizer-fixture/derived/Build/Products/Debug-xros/VXRuntimeHost.app"
codesign --verify --deep --strict "$APP"
xcrun devicectl --timeout 180 device install app \
  --device "$VXRT_DEVICE_ID" \
  "$APP"
```

## After-install instructions

### 1. Copy VRChat game data to Vision Pro

Copy your Windows `VRChat/` install folder into `Documents/root/VRChat` inside the `${XROS_BUNDLE_PREFIX}.VRChat` app data container:

```sh
source local/env.sh
xcrun devicectl --timeout 600 device copy to \
  --device "$VXRT_DEVICE_ID" \
  --domain-type appDataContainer \
  --domain-identifier "${XROS_BUNDLE_PREFIX}.VRChat" \
  --source "$VRCHAT_ASSET_ROOT" \
  --destination Documents/root/VRChat
```

> **Important:** Never pass `--remove-existing-content true` to `xcrun devicectl device copy to` — it wipes the entire `Documents/` container including your installed game files, saved login cookies, and `Documents/Worlds/`.

Turn on both PSVR2 Sense controllers and open **VRChat** from the Vision Pro Home View. Sign in once; your session persists across launches. Without any `.vrcw` files in `Documents/Worlds/`, VRChat boots into the default Error World.

### 2. Install and switch custom `.vrcw` worlds

On launch, the app creates `Documents/Worlds/` (visible in the Vision Pro **Files** app under **On My Apple Vision Pro → VRChat → Worlds**) and automatically boots into the **most recently modified `.vrcw` file** in that folder.

- **From your Mac (CLI):**
  ```sh
  ./tools/push_vrchat_world.sh /path/to/MyWorld.vrcw
  ```
- **Directly on Vision Pro (Files / AirDrop):**
  AirDrop or copy any PC-built `.vrcw` into **Files → On My Apple Vision Pro → VRChat → Worlds**, then relaunch **VRChat**.
- **Return to the Error World:**
  Delete all `.vrcw` files from `Documents/Worlds/`.

### 3. Building PC `.vrcw` worlds on an Apple Silicon Mac (ALCOM + Unity `2022.3.22f1`)

Worlds must be built for **Windows (`StandaloneWindows64`)** — Quest/Android `.vrcw` files will not load in the PC VRChat client.

1. Install **Unity `2022.3.22f1`** (ARM64 Editor works) with the **Windows Build Support (Mono)** module, and manage your world project with **ALCOM**.
2. If a downloaded world `.zip` fails to export with `DllNotFoundException: vrc_fast_crypto` (macOS Gatekeeper blocking quarantined SDK `.dylib` plugins), quit Unity, clear quarantine, and reopen Unity:
   ```sh
   xattr -dr com.apple.quarantine "/path/to/WorldProject"
   ```
3. In the VRChat SDK Builder, select **Windows**, resolve validations, and click **Build & Test New Build**.
   - A `Win32Exception: Cannot find the specified file` at the very end is harmless — it only means the SDK tried to launch the Windows VRChat client *after* exporting the `.vrcw` (optionally set **VRChat SDK → Settings → VRChat Client** to `/usr/bin/true`).
   - Grab the built file from:
     ```text
     ~/Library/Application Support/VRChat/VRChat/Worlds/scene-StandaloneWindows64-<SceneName>.vrcw
     ```
4. Push it to your Vision Pro with `./tools/push_vrchat_world.sh`.

### 4. Updating VRChat after a Steam update

1. Update your Windows `VRChat/` install and refresh `build/private/vrchat/inputs/`.
2. Re-run step 2 (AOT compile) and steps 3–4 (build & reinstall the app) above. If VRChat adds new DLLs, add them to [tools/vrchat_aot.json](tools/vrchat_aot.json) and check `Documents/aot.misses`.
3. Recopy `$VRCHAT_ASSET_ROOT` to `Documents/root/VRChat` **without** `--remove-existing-content true` so your saved login and `Documents/Worlds/` stay intact.

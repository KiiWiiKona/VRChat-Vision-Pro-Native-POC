# VRChat on Apple Vision Pro (`VRChatAVP`)

This project runs the Windows PC version of **VRChat** (`VRChat.exe`, Unity `2022.3.22f1` IL2CPP, D3D11 + OpenVR via `xrizer` → `klepton_openxr`) **natively and standalone on Apple Vision Pro**—no PC streaming, no external SteamVR, and no Mac connection required while playing. A Mac performs the one-time ahead-of-time (AOT) compilation, Metal shader pre-compilation, and app installation.

You must supply your own Windows Steam copy of *VRChat*. This repository contains only the runtime, translation tooling, and build scripts—no VRChat game assets, Unity SDK packages, `.vrcw` worlds, or VRChat Inc. / Valve / Microsoft binaries are included or redistributed.

---

## Status — Does it work?

**Yes (Offline Testing Mode).** Account login, profile, friends list, VRChat menus, PC avatar downloading/switching, 3-point VR tracking, PlayStation VR2 Sense controllers, spatial audio, and local PC-built `.vrcw` worlds all run natively on Apple Vision Pro at a locked **30–40 FPS**.

- **Why "Offline Testing Mode" still has login & avatars (but not public worlds):** Launching `VRChat.exe` directly bypasses Easy Anti-Cheat (`start_protected_game.exe`). VRChat's HTTPS web API (`api.vrchat.cloud`) does not require EAC attestation, so login, UI, friends, and PC avatars work normally. Joining online/public multiplayer instances requires Windows kernel-mode EAC attestation (`EasyAntiCheat_EOS.sys`), which cannot run on visionOS, so VRChat restricts unattested clients to local SDK test worlds (`.vrcw`).
- **Local `.vrcw` world auto-loader:** `vrchat_start()` creates `Documents/Worlds/` (exposed in the Vision Pro **Files** app under **On My Apple Vision Pro → VRChat → Worlds**) and automatically boots into the most recently modified `.vrcw` file, or falls back to the Error World when empty.
- **Crisp foveated Vision Pro display & tuned frame pacing:** Runs with **237** pre-compiled visionOS `.metallib` shaders (`bundle/shadercache/`), **CompositorServices foveated display** (`VXFoveationDefault=1`, `VXRenderQualityDefault=0.50`, `VXBaseResolutionDefault=2048`), **MetalFX** spatial upscaling (`VXRT_RENDER_SCALE=0.75`, `VXRT_OVERSCAN=0.08`), `VXRT_SHARPEN=0.25`, `VXRT_REPROJ_FILTER=bilinear`, `VXRT_VISMASK=off` (full edge-to-edge FOV with no bottom hidden-area mask bar), `VXRT_MSAA_MAX=4`, `VXRT_MAX_ANISOTROPY=8`, and `VXRT_GPU_BUDGET_MB=3072`.
- **Full encrypted networking & Unity plugin compatibility:** Implements full `bcrypt.dll` crypto (AES-GCM/CBC/ECB, PKCS7, SHA-1/256/384/512, MD5, reusable HMAC) for `PhotonEncryptorPlugin.dll`, WinRT `Windows.Networking.Connectivity.NetworkInformation` for `NativeProcess.dll`, and COM/`msvfw32`/`shlwapi` shims for `AVProMovieCapture.dll`.
- **PSVR2 Sense controllers & visionOS polish:** Tracked via `VXNativeXRTracking.swift` and `third_party/klepton_openxr/src/core.c`, with a dynamic loading card (`VXLoading.swift`) and layered 3D VRChat visionOS app icon (`AppIcon.solidimagestack`).

---

## How it works

VRChat PC is a Windows x86-64 Unity `2022.3.22f1` IL2CPP application built for Direct3D 11 and OpenVR. Four layers translate it onto visionOS:

1. **Ahead-of-Time x86-64 → ARM64 Recompilation (`vxrt-aot`):**
   visionOS disallows runtime JIT code generation. `tools/skyrim_aot_pipeline.py` (configured via [tools/vrchat_aot.json](tools/vrchat_aot.json)) compiles `VRChat.exe` and 32 companion DLLs (`UnityPlayer.dll`, `GameAssembly.dll`, `baselib.dll`, `XRSDKOpenVR.dll`, `PhotonEncryptorPlugin.dll`, `NativeProcess.dll`, `AVProVideo.dll`, `AVProMovieCapture.dll`, `vrc_fast_crypto.dll`, `vrc_image_loader.dll`, `vrc_texture_direct_copy.dll`, `phonon.dll`, `EOSSDK-Win64-Shipping.dll`, etc.) into **61 signed ARM64 frameworks** (`VXA_*.framework`) in a fixed arena (`0x7000000000`).
2. **Windows Compatibility Layer (`VXRuntime`):**
   Implements Win32, `bcrypt.dll` crypto (`client.c`, `aes_gcm.c`), WinRT/COM (`com.c`), multimedia/shell shims (`extras.c`), networking/TLS (`net.c`), filesystem overlay (`VXRT_OVERLAY`), and Steamworks stubs (`VXRT_STEAM_STUB=1`).
3. **Direct3D 11.1 → Metal Renderer (`VXRuntime/src/d3d11*.m`, `dxbc.c`, `dxgi.m`):**
   Translates DXBC shaders and D3D11 calls to Metal, backed by pre-compiled `.metallib` libraries and **MetalFX** spatial upscaling.
4. **OpenVR (`xrizer`) → OpenXR (`klepton_openxr`) → visionOS (`VXRuntime/src/xrizer_xros_*.{m,c}`):**
   Bridges VRChat's `XRSDKOpenVR.dll` through `xrizer` and Klepton OpenXR to Apple `CompositorServices` and `ARKit`, synchronizing stereo eye textures to Metal and tracking PSVR2 Sense controllers.

---

## Requirements

- **Your own Windows PC install of VRChat** (verified with Steam Windows x64 Unity `2022.3.22f1`).
- **Apple-silicon Mac** with Xcode 26 + visionOS SDK installed.
- **Paid Apple Developer account** (required for Increased Memory Limit and Extended Virtual Addressing entitlements on visionOS).
- **Apple Vision Pro** in Developer Mode paired with Xcode, plus **two PlayStation VR2 Sense controllers**.
- Tools via Homebrew:
  ```sh
  brew install xcodegen python mingw-w64
  ```

---

## Setup, Build & Deploy

See [AVP-INSTALL.md](AVP-INSTALL.md) for the condensed install checklist, [AFTER-INSTALL.md](AFTER-INSTALL.md) for getting/building/installing `.vrcw` worlds and updates, and [AGENTS.md](AGENTS.md) for developer/agent guidelines.

### 1. Configure `local/env.sh`
Copy [local.example.sh](local.example.sh) to `local/env.sh` (git-ignored) and set your Apple Developer Team ID, bundle prefix, Vision Pro UDID (`xcrun devicectl list devices`), and local VRChat PC install path:
```sh
mkdir -p local && cp local.example.sh local/env.sh
```
```sh
export XROS_TEAM_ID="YOUR_TEAM_ID"
export XROS_BUNDLE_PREFIX="com.yourname.vrchatvr"
export VXRT_DEVICE_ID="YOUR_VISION_PRO_UDID"
export XROS_ALLOW_PROVISIONING=1
export VRCHAT_ASSET_ROOT="/path/to/VRChat"
export SKYRIM_ASSET_ROOT="$VRCHAT_ASSET_ROOT"
```

### 2. Build visionOS AOT Frameworks (`game_fw`)
```sh
set -a && source local/env.sh && set +a
python3 tools/skyrim_aot_pipeline.py \
  --config tools/vrchat_aot.json \
  --out build/private/vrchat/aot-xros \
  --target xros --build
ln -sfn "$PWD/build/private/vrchat/aot-xros/game_fw" \
  VXRuntime/build/xros-xrizer-fixture/game_fw
```
Verify `VXRuntime/build/xros-xrizer-fixture/game_fw` contains all `61` `VXA_*.framework` bundles.

### 3. Build and install the visionOS app
```sh
set -a && source local/env.sh && set +a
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

APP="VXRuntime/build/xros-xrizer-fixture/derived/Build/Products/Debug-xros/VXRuntimeHost.app"
codesign --verify --deep --strict "$APP"
xcrun devicectl --timeout 180 device install app --device "$VXRT_DEVICE_ID" "$APP"
```

### 4. Copy game files and load `.vrcw` worlds
1. Copy your Windows `VRChat/` folder into `Documents/root/VRChat` inside `${XROS_BUNDLE_PREFIX}.VRChat` via `xcrun devicectl device copy to` (**never** pass `--remove-existing-content true`, as it wipes `Documents/`, saved login state, and `Documents/Worlds/`).
2. Push any PC-built (`StandaloneWindows64`) `.vrcw` world to the headset with:
   ```sh
   ./tools/push_vrchat_world.sh /path/to/MyWorld.vrcw
   ```
   Or drop `.vrcw` files directly into **Files → On My Apple Vision Pro → VRChat → Worlds** on Vision Pro. See [AVP-INSTALL.md](AVP-INSTALL.md) for Apple Silicon Mac Unity `2022.3.22f1` + ALCOM build notes (including clearing `com.apple.quarantine` on downloaded world projects).

---

## Repository Layout

| Folder / File | Contents |
| --- | --- |
| `VXRuntime/` | x86-64→ARM64 AOT compiler, Win32/`bcrypt`/WinRT/COM/Steam stubs, D3D11.1→Metal renderer, visionOS host app (`VXRuntime/xros/app/`) |
| `third_party/klepton_openxr/` | visionOS OpenXR provider adapted from Klepton (`XR_EXT_local_floor`, PSVR2 Sense controller bindings) |
| `third_party/xrizer/` | OpenVR→OpenXR runtime with Apple/Metal support |
| `tools/` | [tools/vrchat_aot.json](tools/vrchat_aot.json), [tools/push_vrchat_world.sh](tools/push_vrchat_world.sh), `skyrim_aot_pipeline.py`, `vxrt_agents.py`, and shader/build helpers |
| `tests/` | Automated portability, pipeline, crypto, and runtime verification tests |
| `AGENTS.md` | Developer & AI agent architecture guide, after-install `.vrcw` guide, invariants, and verification commands |
| `AVP-INSTALL.md` | Condensed Vision Pro setup & install steps |
| `AFTER-INSTALL.md` | After-install guide: getting/building PC `.vrcw` worlds on Mac/Windows, installing & switching worlds, updates, and troubleshooting |

### Developer Verification Checks
```sh
./third_party/klepton_openxr/build-test.sh
XROS_PROBE_SDK=xros ./VXRuntime/tests/test_xrizer_xros_static_link.sh
make -C VXRuntime build/vxrt build/vxrt-aot aot-jump-bound-check xros-settings-check xros-prune-check native-vr-unit-check
python3 tools/vxrt_agents.py check
```

---

## Credits & Licensing

This fork builds on the **Skyrim VR Vision Pro** (`VXRuntime`) platform, which grew out of **[VeRantyx](https://github.com/Ag3497120/VeRantyx)** ([docs/VERANTYX_UPSTREAM_README.md](docs/VERANTYX_UPSTREAM_README.md), MIT [LICENSE](LICENSE)) and integrates:

- **[xrizer](https://github.com/Supreeeme/xrizer)** (GPL-3.0-or-later)
- **Klepton** OpenXR / controller code (MIT)
- Parts adapted from **Wine** and **FFmpeg** (LGPL-2.1-or-later)
- **AMD FidelityFX CAS** (MIT)
- Khronos OpenXR and Valve OpenVR headers

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for complete license notices. *VRChat* and the VRChat logo are trademarks of VRChat Inc. Steam, SteamVR, OpenXR, OpenVR, and Unity belong to their respective owners. This project is not affiliated with VRChat Inc., Unity Technologies, Valve, Khronos, or Apple.

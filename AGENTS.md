# VRChatAVP (VRChat Offline Testing Mode) — Native Darwin / Apple Vision Pro Port

## Start here

This repository runs the Windows x64 PC version of **VRChat** (`VRChat.exe`, Unity `2022.3.22f1` IL2CPP, D3D11 + OpenVR via `xrizer` -> `klepton_openxr`) natively and standalone on Apple Vision Pro (`xros`, bundle `<XROS_BUNDLE_PREFIX>.VRChat`, display name `VRChat`).

VRChat launches directly into `VRChat.exe` (bypassing Easy Anti-Cheat / `start_protected_game.exe`, the official SDK **Offline Testing Mode** path). Because VRChat's HTTPS web API does not require EAC attestation, account login, profile, friends list, UI, and downloading/switching PC avatars work normally, while joining online/public multiplayer world instances is rejected by VRChat's servers without kernel-mode EAC. Local PC-built `.vrcw` worlds load directly from `Documents/Worlds/`.

Background reference docs from the underlying VXRuntime / Skyrim VR architecture live in [plans/2026-11-08-skyrim-vr-native-darwin-aot.md](plans/2026-11-08-skyrim-vr-native-darwin-aot.md), [research/2026-11-08-avp-play-xrizer.md](research/2026-11-08-avp-play-xrizer.md), `third_party/xrizer/README.md`, and `SOURCE.md`. User-facing install and world-building guides live in [AVP-INSTALL.md](AVP-INSTALL.md) and [AFTER-INSTALL.md](AFTER-INSTALL.md). Always verify actual source files, [tools/vrchat_aot.json](tools/vrchat_aot.json), and runtime behavior directly before relying on legacy docs.

> **CRITICAL CONTAINER RULE:**
> **NEVER pass `--remove-existing-content true` to `xcrun devicectl device copy to`.** It wipes the entire `Documents/` / `Documents/root/` app container (including the installed `Documents/root/VRChat` game files, saved login/AppData state, and `Documents/Worlds/`). Always copy individual files or subdirectories without `--remove-existing-content true`.

## Architecture and key files

- **Final target:** Standalone Apple Vision Pro execution configured via git-ignored `local/env.sh` (`XROS_TEAM_ID`, `XROS_BUNDLE_PREFIX`, `VXRT_DEVICE_ID`, `VRCHAT_ASSET_ROOT`, `SKYRIM_ASSET_ROOT="$VRCHAT_ASSET_ROOT"`). A Mac builds the AOT frameworks (`build/private/vrchat/aot-xros/game_fw`), pre-compiles visionOS `.metallib` shaders (`build/private/vrchat/shadercache-xros/`), and installs `VXRuntimeHost.app` (`<XROS_BUNDLE_PREFIX>.VRChat`). Keep `ets2_start`, `skyrimvr_start`, and `phasmo_start` in `VXRuntime/xros/app/Sources/main.m` untouched.
- **CPU Recompilation & AOT Pipeline:** Use `python3 tools/skyrim_aot_pipeline.py --config tools/vrchat_aot.json --out build/private/vrchat/aot-xros --target xros --build`. [tools/vrchat_aot.json](tools/vrchat_aot.json) compiles `VRChat.exe` plus 32 DLLs (`UnityPlayer.dll`, `GameAssembly.dll`, `baselib.dll`, `libsodium.dll`, `XRSDKOpenVR.dll`, `msvcp140.dll`, `OVRLipSync.dll`, `EOSSDK-Win64-Shipping.dll`, `discord_partner_sdk.dll`, `phonon.dll`, `audioplugin_phonon.dll`, `AudioPluginOculusSpatializer.dll`, `AudioPluginInvalidFilter.dll`, `Audio360.dll`, `vrc_image_loader.dll`, `vrc_fast_crypto.dll`, `vrc_texture_direct_copy.dll`, `lib_burst_generated.dll`, `nnnoiseless.dll`, `opus.dll`, `liblzma.dll`, `PhotonEncryptorPlugin.dll`, `GPUUtilities.dll`, `NativeProcess.dll`, `xaudio2_9redist.dll`, `AVProVideo.dll`, `AVProMovieCapture.dll`, `AudioPluginAVProMovieCapture.dll`, `AVProVideoWinRT.dll`, `KlakSpout.dll`, `TrueAudioNext.dll`, `portmidi.dll`) into **61** `VXA_*.framework` bundles. Keep `VXRuntime/build/xros-xrizer-fixture/game_fw` symlinked to `build/private/vrchat/aot-xros/game_fw`. Pinned `splits_*.txt` and `roots_*.txt` live under git-ignored `build/private/vrchat/inputs/`.
- **VRChat-Specific Win32 / Crypto / COM / WinRT Shims:**
  - `VXRuntime/src/client.c` and `VXRuntime/src/aes_gcm.{c,h}`: `bcrypt.dll` crypto required by `PhotonEncryptorPlugin.dll` (AES-GCM/CBC/ECB, PKCS7, SHA-1/256/384/512, MD5, reusable HMAC with flags `0x28`, short `cbInput = 8` `ChainingMode` property handling, and variable-key/nonce/tag `vx_gcm_seal_k` / `vx_gcm_open_k`).
  - `VXRuntime/src/com.c`: `CreateBindCtx`, `CreateItemMoniker`, `GetRunningObjectTable`, `CoGetObjectContext`, `OleCreatePropertyFrame` (`#417`), 24-byte Windows `HSTRING_HEADER` layout (`_Static_assert(sizeof(hstring) == 24)`), and WinRT `Windows.Networking.Connectivity.NetworkInformation` (`INetworkInformationStatics` / `IConnectionProfile` / `IConnectionCost` returning `NetworkCostType::Unrestricted` for `NativeProcess.dll`).
  - `VXRuntime/src/extras.c`: `VirtualLock`, `AvSetMmThreadCharacteristicsA`, `AvSetMmThreadPriority`, `msvfw32.dll` (`IC*` stubs for `AVProMovieCapture.dll`), and `shlwapi.dll` `QISearch` (`#219`).
- **OpenVR (`xrizer`) -> OpenXR (`klepton_openxr`) -> Vision Pro Compositor & Controllers:**
  - VRChat's `XRSDKOpenVR.dll` renders through `xrizer` and `klepton_openxr` into Vision Pro's `CompositorServices` stereo layer (`VXApp.swift`, `VXImmersive.swift`, `VXOverlay.swift`, `VXSettings.swift`, `VXRuntime/src/native_vr_present.m`, `VXRuntime/src/xrizer_xros_fixture.{h,m}`, `VXRuntime/src/xrizer_xros_host.m`).
  - PSVR2 Sense controllers are tracked via `VXNativeXRTracking.swift`, `VXRuntime/src/xrizer_xros_controllers.{h,c}`, and `third_party/klepton_openxr/src/core.c`.
  - Keep Klepton's own extension list and unit tests passing (`./third_party/klepton_openxr/build-test.sh`).
- **D3D11 -> Metal Renderer & Pre-compiled Shader Cache (`VXRuntime/src/d3d11*.m`, `VXRuntime/src/dxbc.c`, `VXRuntime/src/shader_cache.m`):**
  - Pre-compiled visionOS `.metallib` shaders live in `build/private/vrchat/shadercache-xros/` (**237** libraries) and are embedded as `bundle/shadercache` via `XROS_SHADER_SET`. Any change to `dxbc.c` MSL output changes FNV-1a cache keys and requires rebuilding affected `.metallib` files to avoid runtime compile stutters.
- **Launch Configuration, Display Tuning & Branding (`VXRuntime/xros/app/Sources/main.m`, `Info.plist`, `project.yml`, `VXSettings.swift`, `VXLoading.swift`, `AppIcon.solidimagestack`):**
  - `vrchat_start()` launches `VRChat.exe -force-d3d11 -logFile <Documents>/Player.log`. When a local world is selected, it appends `--url=create?roomId=999999999&hidden=true&name=BuildAndRun&url=<url> --enable-debug-gui --enable-sdk-log-levels`.
  - Tuned Vision Pro display defaults (sharp text/edges at a locked 30–40 FPS): `Info.plist` keys `VXFoveationDefault=1`, `VXRenderQualityDefault=0.50`, `VXBaseResolutionDefault=2048` (passed via `XROS_EXTRA_APP_FLAGS`), combined with `vrchat_start()` env defaults `VXRT_RENDER_SCALE=0.75`, `VXRT_OVERSCAN=0.08`, `VXRT_SHARPEN=0.25`, `VXRT_REPROJ_FILTER=bilinear`, `VXRT_VISMASK=off` (prevents the default `d=0.14` hidden-area mesh from showing as a bottom black bar on closer light seals), `VXRT_MSAA_MAX=4`, `VXRT_MAX_ANISOTROPY=8`, `VXRT_GPU_BUDGET_MB=3072`, and `VXRT_STAGE_EYE_HEIGHT=1.55`. (Avoid `renderQuality=1.0` with `bicubic` reprojection on M2 Vision Pro: the 90 Hz compositor saturates the GPU at `10–12 ms` and drops VRChat to `15–20 FPS`.)
  - `VXRuntime/xros/app/Icon/Assets.xcassets/AppIcon.solidimagestack` holds the 3-layer visionOS VRChat icon (`Back.png`, `Middle.png`, `Front.png`).
- **Provenance & Licensing:** GPL/LGPL reuse (including `xrizer` and AVP Play / Klepton changes) is authorized while preserving source/license notices and `THIRD_PARTY_NOTICES.md`. Keep Wine (`LGPL-2.1-or-later`) and FFmpeg (`LGPL-2.1-or-later`, no GPL parts) strictly scoped to their existing files and documented notices. Never copy ReactOS code, never fake ownership, and never commit personal Apple IDs/UDIDs/paths or `local/` / `build/private/` game/AOT/shader artifacts.

## After-install instructions (game data, `.vrcw` worlds, updates, diagnostics)

### 1. Copy VRChat PC game files to Vision Pro (first install)

After installing `VXRuntimeHost.app`, copy your Windows Steam `VRChat/` folder into `Documents/root/VRChat` inside the `${XROS_BUNDLE_PREFIX}.VRChat` container (without `--remove-existing-content true`):

```sh
source local/env.sh
xcrun devicectl --timeout 600 device copy to \
  --device "$VXRT_DEVICE_ID" \
  --domain-type appDataContainer \
  --domain-identifier "${XROS_BUNDLE_PREFIX}.VRChat" \
  --source "$VRCHAT_ASSET_ROOT" \
  --destination Documents/root/VRChat
```

Turn on both paired PSVR2 Sense controllers and open **VRChat** from the Vision Pro Home View. Sign in once — your login session persists in `Documents/` across app updates as long as `--remove-existing-content true` is never used.

### 2. Installing and switching `.vrcw` worlds

On launch, `vrchat_start()` creates `Documents/Worlds/` (exposed in the Vision Pro **Files** app under **On My Apple Vision Pro -> VRChat -> Worlds** via `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace`). World selection priority:

1. Explicit `VXRT_VRCHAT_WORLD_URL` environment variable (e.g., `file:///Z:/...`)
2. Most recently modified `*.vrcw` file in `Documents/Worlds/` (automatically URL-encoded to `file:///Z:/...`)
3. No `.vrcw` file present -> boots into the default VRChat Error World

**Install a `.vrcw` from your Mac (CLI):**

```sh
./tools/push_vrchat_world.sh /path/to/MyWorld.vrcw
```

**Install or manage `.vrcw` files directly on Vision Pro:**
- AirDrop or copy any PC-built `.vrcw` into **Files -> On My Apple Vision Pro -> VRChat -> Worlds**, then relaunch **VRChat**.
- When multiple `.vrcw` files are in `Documents/Worlds/`, the most recently modified file loads automatically. Delete all `.vrcw` files from `Documents/Worlds/` to return to the Error World.

### 3. Building PC `.vrcw` worlds on an Apple Silicon Mac (ALCOM + Unity `2022.3.22f1`)

- **Required target:** Build for **Windows (`StandaloneWindows64`)** using Unity `2022.3.22f1` (ARM64 Editor works) with the **Windows Build Support (Mono)** module installed. Quest/Android `.vrcw` builds will not load in the Windows PC VRChat client.
- **Fix macOS Gatekeeper quarantine errors:** Downloaded world `.zip` archives often retain `com.apple.quarantine` on SDK native plugins (`libvrc_fast_crypto.dylib`, `libvrc_shader_compiler_plugin.dylib`), causing `DllNotFoundException: vrc_fast_crypto` during export. Quit Unity, clear quarantine, and reopen Unity:
  ```sh
  xattr -dr com.apple.quarantine "/path/to/WorldProject"
  ```
- **Ignore or silence Apple Silicon `mprotect returned EACCES` spam:** `UdonSharpEditorManager.PatchInspectorTitleIfNeeded()` (`Packages/com.vrchat.worlds/Integrations/UdonSharp/Editor/UdonSharpEditorManager.cs:816`) throws a cosmetic Harmony `mprotect` error every editor tick on Apple Silicon. It does not affect builds; wrapping `harmony.Patch(...)` in `try { ... } catch (Exception) { }` silences it.
- **Locate the built `.vrcw`:** Click **Build & Test New Build** in the VRChat SDK Builder. Unity writes the PC bundle to:
  ```text
  ~/Library/Application Support/VRChat/VRChat/Worlds/scene-StandaloneWindows64-<SceneName>.vrcw
  ```
  A `Win32Exception: Cannot find the specified file` at the very end is harmless — it only means the SDK tried to launch the Windows VRChat client *after* the `.vrcw` finished exporting (optionally set **VRChat SDK -> Settings -> VRChat Client** to `/usr/bin/true`). Then push it with `./tools/push_vrchat_world.sh`.

### 4. Updating VRChat after a Steam update

1. Update the Windows PC `VRChat/` install and refresh `build/private/vrchat/inputs/`.
2. Re-run the AOT pipeline (`tools/skyrim_aot_pipeline.py --config tools/vrchat_aot.json --out build/private/vrchat/aot-xros --target xros --build`). If new DLLs were introduced, add them to `tools/vrchat_aot.json` and check `Documents/aot.misses` after a test launch.
3. Rebuild and reinstall `VXRuntimeHost.app` (see command below).
4. Copy the updated `$VRCHAT_ASSET_ROOT` to `Documents/root/VRChat` **without** `--remove-existing-content true` so saved login state and `Documents/Worlds/` stay intact.

### 5. Pulling logs and diagnostics from Vision Pro

Runtime logs are written to `Documents/Player.log`, `Documents/host_log-*.jsonl`, and `Documents/aot.misses`:

```sh
source local/env.sh
xcrun devicectl device copy from \
  --device "$VXRT_DEVICE_ID" \
  --domain-type appDataContainer \
  --domain-identifier "${XROS_BUNDLE_PREFIX}.VRChat" \
  --source Documents/Player.log \
  --destination /tmp/vrchat_Player.log
```

## How to work

- Keep `VXRuntime/` changes clean, bounded, and tested. No JIT, debugger-assisted execution, or runtime CPU code generation on visionOS.
- Native C/Objective-C callbacks exposed to Windows x86-64 guest code must use `WINAPI` (`__attribute__((ms_abi))`) and verified ABI/vtable layouts (`ID3D11DeviceContext1`, `bcrypt.dll`, WinRT/COM, and Steamworks stubs).
- After building `VXRuntimeHost.app`, always verify:
  - `Info.plist` (`CFBundleIdentifier`, `CFBundleDisplayName`, `VXDefaultLaunch`, `VXStartWindow`, `VXFoveationDefault`, `VXRenderQualityDefault`, `VXBaseResolutionDefault`),
  - `Frameworks/` contains all **61** `VXA_*.framework` directories,
  - `bundle/shadercache/` contains all **237** `.metallib` files,
  - `codesign --verify --deep --strict` passes cleanly.
- Do not install or launch onto a physical headset while the user is actively playing without checking or coordinating, and never commit `local/` or `build/private/` artifacts.

## Verification and build commands

Run the non-interactive runtime, OpenXR, crypto, and portability checks relevant to your changes:

```sh
./third_party/klepton_openxr/build-test.sh
XROS_PROBE_SDK=xros ./VXRuntime/tests/test_xrizer_xros_static_link.sh
make -C VXRuntime build/vxrt build/vxrt-aot aot-jump-bound-check xros-settings-check xros-prune-check native-vr-unit-check
python3 tools/vxrt_agents.py check
```

For signed Vision Pro device builds (`VXRuntimeHost.app` for `<XROS_BUNDLE_PREFIX>.VRChat`), source `local/env.sh` and run:

```sh
source local/env.sh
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

Always distinguish static checks, unit tests, simulator probes, and physical headset verification in your reporting, and report only directly observed commands, file paths, symbols, and outputs.

`AGENTS.md` is the instruction source. After editing it, run `python3 tools/vxrt_agents.py sync` and `python3 tools/vxrt_agents.py check`; do not hand-edit generated agent rules.

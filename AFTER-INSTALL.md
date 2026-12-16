# After-Install Guide & Getting New Worlds (`.vrcw`)

Once **VRChat** (`<XROS_BUNDLE_PREFIX>.VRChat`) is built and installed on your Apple Vision Pro (see [AVP-INSTALL.md](AVP-INSTALL.md)), use this guide to finish first-time setup, build or acquire new `.vrcw` worlds, switch between worlds on the headset, and update VRChat safely.

---

## 1. First-time setup on Vision Pro

### Copy your VRChat PC game data
If you have not copied the Windows Steam `VRChat/` folder into the app container yet:

```sh
source local/env.sh
xcrun devicectl --timeout 600 device copy to \
  --device "$VXRT_DEVICE_ID" \
  --domain-type appDataContainer \
  --domain-identifier "${XROS_BUNDLE_PREFIX}.VRChat" \
  --source "$VRCHAT_ASSET_ROOT" \
  --destination Documents/root/VRChat
```

> **CRITICAL:** Never pass `--remove-existing-content true` to `xcrun devicectl device copy to`. It deletes the entire `Documents/` container, wiping your installed game files, saved VRChat login session, and `Documents/Worlds/`.

### First launch & sign-in
1. Turn on both paired **PlayStation VR2 Sense controllers**.
2. Open **VRChat** from the Vision Pro Home View.
3. Sign into your VRChat account on the in-game login screen. Your session persists across launches.
4. Without any `.vrcw` files in `Documents/Worlds/`, VRChat starts in the default **Error World** — your profile, friends list, menus, and PC avatars all work normally, while joining online/public multiplayer worlds is disabled by VRChat's servers because Easy Anti-Cheat cannot run on visionOS.

---

## 2. How to get new worlds (`.vrcw`) for this build

Because this port runs the **Windows PC** VRChat client (Unity `2022.3.22f1`), every world you install **must be built for Windows (`StandaloneWindows64`)** as a `.vrcw` asset bundle. Quest/Android `.vrcw` builds will not load.

### Where to find world projects
Download any Unity VRChat SDK3 **PC** world project (or create your own):
- Creator sites such as **Gumroad**, **Booth**, **Jinxxy**, or **GitHub** (search for free or paid VRChat PC world Unity packages / projects targeting **Unity `2022.3.22f1`** and **VRChat SDK3 Worlds**).
- Prefer projects marked **PC** (or **PC + Quest**, then build the **Windows** target).
- If a world page lists optional paid tools like *Bakery GPU Lightmapper*, you usually **do not** need to buy them as long as the download already includes pre-baked lightmaps.

### Option A — Build `.vrcw` on your Apple Silicon Mac (ALCOM + Unity `2022.3.22f1`)

You do **not** need a Windows PC or cloud VM for most worlds — you can build PC `.vrcw` bundles directly on your Mac:

1. **Install Unity `2022.3.22f1` and ALCOM:**
   - Install **Unity `2022.3.22f1`** (the Apple Silicon ARM64 editor works fine).
   - Make sure the **`Windows Build Support (Mono)`** module is installed for `2022.3.22f1` (without it, Unity cannot compile Windows `.vrcw` bundles).
   - Install **ALCOM** (the macOS VRChat Creator Companion alternative) to manage VPM packages and open projects.
2. **Extract the world project & clear macOS quarantine:**
   - Unzip the downloaded world project.
   - **Important:** macOS marks downloaded `.zip` contents with `com.apple.quarantine`, which causes Gatekeeper to block the VRChat SDK's macOS `.dylib` plugins (`libvrc_fast_crypto.dylib`, `libvrc_shader_compiler_plugin.dylib`) and fail the build with `DllNotFoundException: vrc_fast_crypto`.
   - Before opening the project in Unity (or after quitting Unity if you already opened it), strip quarantine:
     ```sh
     xattr -dr com.apple.quarantine "/path/to/YourWorldProject"
     ```
3. **Open the project in Unity `2022.3.22f1` (via ALCOM):**
   - If the Unity Console spams `Exception: mprotect returned EACCES` from `UdonSharpEditorManager.cs:816`, it is harmless cosmetic Apple Silicon noise and does not affect world builds. (Optional: wrap `harmony.Patch(...)` in `Packages/com.vrchat.worlds/Integrations/UdonSharp/Editor/UdonSharpEditorManager.cs` inside `try { ... } catch (Exception) { }` to silence it.)
   - Open the world's main `.unity` scene (typically under `Assets/Scenes/`).
4. **Build the Windows `.vrcw` bundle:**
   - Open **VRChat SDK → Show Control Panel** and sign in under **Authentication**.
   - Switch to the **Builder** tab and confirm **Selected Platform** is set to **Windows**.
   - Click **Auto Fix** on any yellow/red validations until it reports *Everything looks good!*.
   - Under **Offline Testing**, click **Build & Test New Build**.
   - Wait for Unity to finish exporting. A single red `Win32Exception: Cannot find the specified file` at the very end is **normal on macOS** — it only means the SDK tried to launch the Windows `VRChat.exe` *after* your `.vrcw` was already saved. (Optionally set **VRChat SDK → Settings → VRChat Client** to `/usr/bin/true` to avoid that error.)
5. **Grab the built `.vrcw` file:**
   Unity saves the PC world bundle to:
   ```text
   ~/Library/Application Support/VRChat/VRChat/Worlds/scene-StandaloneWindows64-<SceneName>.vrcw
   ```
   > **Tip:** Copy or rename it to a descriptive filename (e.g., `CozyApartment.vrcw`) before installing so multiple worlds do not overwrite `scene-StandaloneWindows64-VRCDefaultWorldScene.vrcw`.

### Option B — Build `.vrcw` on a Windows PC (or Windows VM)

If a specific world uses Windows-only editor shaders/plugins (e.g., certain Poiyomi or custom native Windows editor tools):
1. Open the project in **VRChat Creator Companion (VCC)** with **Unity `2022.3.22f1`** (Windows Build Support).
2. In **VRChat SDK → Builder**, select **Windows** and click **Build & Test New Build**.
3. Copy the resulting `.vrcw` from `%LOCALAPPDATA%Low\VRChat\VRChat\Worlds\` to your Mac or AirDrop/transfer it to your Vision Pro.

---

## 3. Installing and switching `.vrcw` worlds on Vision Pro

On launch, **VRChat** automatically creates `Documents/Worlds/` inside its container and exposes it in the Vision Pro **Files** app under **On My Apple Vision Pro → VRChat → Worlds**.

### Method 1 — Push from your Mac (recommended)

```sh
./tools/push_vrchat_world.sh "/path/to/MyWorld.vrcw"
```

This copies the `.vrcw` directly into `Documents/Worlds/` on your Vision Pro without touching your game data or saved login.

### Method 2 — Copy or AirDrop directly on Vision Pro

1. AirDrop your `.vrcw` file from your Mac to your Vision Pro (or save it to iCloud Drive).
2. Open the **Files** app on Vision Pro and move/copy the `.vrcw` into **On My Apple Vision Pro → VRChat → Worlds**.
3. Force-close and relaunch **VRChat**.

### How world selection works

VRChat selects which world to boot in this order:
1. Explicit `VXRT_VRCHAT_WORLD_URL` environment variable (advanced/dev launches).
2. **The most recently modified `*.vrcw` file** inside `Documents/Worlds/`.
3. If `Documents/Worlds/` contains no `.vrcw` files, VRChat boots into the default **Error World**.

**Switching worlds:**
- To load a new world, push or drop its `.vrcw` into `Documents/Worlds/` — because it is the newest file, it loads automatically on next launch.
- To switch back to an older world already in `Documents/Worlds/`, either delete the newer `.vrcw` file(s) in the Vision Pro **Files** app or re-push the world you want with `./tools/push_vrchat_world.sh` so its timestamp becomes newest.
- To return to the default **Error World**, delete all `.vrcw` files in `Documents/Worlds/`.

---

## 4. Updating VRChat after a Steam update

When VRChat updates on Steam, your Mac needs to re-AOT the updated binaries before copying them to Vision Pro:

1. Let Steam update your Windows PC `VRChat/` install and refresh `build/private/vrchat/inputs/`.
2. Re-run the AOT build:
   ```sh
   set -a && source local/env.sh && set +a
   python3 tools/skyrim_aot_pipeline.py \
     --config tools/vrchat_aot.json \
     --out build/private/vrchat/aot-xros \
     --target xros --build
   ```
   (If the update added new native DLLs, add them to [tools/vrchat_aot.json](tools/vrchat_aot.json) and check `Documents/aot.misses` after launching.)
3. Rebuild and reinstall the Vision Pro app (steps 3–4 in [AVP-INSTALL.md](AVP-INSTALL.md)).
4. Recopy `$VRCHAT_ASSET_ROOT` into `Documents/root/VRChat` **without** `--remove-existing-content true` so your saved login and `Documents/Worlds/` stay untouched.

---

## 5. Quick troubleshooting

- **World fails to load / stuck on Error World:**
  - Verify the `.vrcw` was built for **Windows (`StandaloneWindows64`)** and Unity **`2022.3.22f1`**, not Android/Quest.
  - Confirm the filename ends in `.vrcw` and sits directly inside `Documents/Worlds/`.
- **Unity Mac export fails with `DllNotFoundException: vrc_fast_crypto`:**
  - Quit Unity, run `xattr -dr com.apple.quarantine "/path/to/WorldProject"`, reopen Unity, and rebuild.
- **Need logs for debugging:**
  Pull `Documents/Player.log`, `Documents/host_log-*.jsonl`, or `Documents/aot.misses` from your Vision Pro:
  ```sh
  source local/env.sh
  xcrun devicectl device copy from \
    --device "$VXRT_DEVICE_ID" \
    --domain-type appDataContainer \
    --domain-identifier "${XROS_BUNDLE_PREFIX}.VRChat" \
    --source Documents/Player.log \
    --destination /tmp/vrchat_Player.log
  ```

# Template for your personal settings. Copy it:   mkdir -p local && cp local.example.sh local/env.sh
# local/ is git-ignored: nothing in it is ever committed. Helper scripts such as tools/push_vrchat_world.sh read
# local/env.sh automatically; for plain `make` or Python commands run   source local/env.sh   in your shell first.
# (VXRT_LOCAL_ENV=<file> reads another file.) Every variable is optional unless marked REQUIRED.

# --- Apple (REQUIRED for a signed build for the headset) ---------------------------------------------------------
# A paid Apple Developer Program team: the app needs the extended-virtual-addressing and increased-memory-limit
# entitlements, which free teams are not granted.
export XROS_TEAM_ID=ABCDE12345                      # 10 characters: developer.apple.com > Membership, or Xcode > Settings > Accounts
export XROS_BUNDLE_PREFIX=com.yourname.vrchatvr     # your reverse-DNS prefix; the VRChat app becomes <prefix>.VRChat
export VXRT_DEVICE_ID=00000000-0000-0000-0000-000000000000   # your Vision Pro: `xcrun devicectl list devices` (Identifier column)
export XROS_ALLOW_PROVISIONING=1                    # first build with a new bundle id: lets Xcode create the App ID

# --- Your own VRChat PC install (REQUIRED) -----------------------------------------------------------------------
# The folder that holds VRChat.exe and VRChat_Data/, from your own Steam download (read only).
export VRCHAT_ASSET_ROOT="$HOME/path/to/steamapps/common/VRChat"
export SKYRIM_ASSET_ROOT="$VRCHAT_ASSET_ROOT"       # used as ${SKYRIM_ASSET_ROOT} by tools/vrchat_aot.json
# Optional (Skyrim VR pipeline only): SteamVR's bin/vrwebhelper/win64 folder (Steam app 250820).
# export STEAMVR_WIN64_DLLS="$HOME/path/to/steamapps/common/SteamVR/bin/vrwebhelper/win64"

# --- Where everything derived from your game goes (all git-ignored, never committed) -----------------------------
# export VXRT_PRIVATE_ROOT="$PWD/build/private"     # default: <checkout>/build/private
# export XROS_GAME_FW="$PWD/build/private/vrchat/aot-xros/game_fw"
# export XROS_SHADER_DIR="$PWD/build/private/vrchat/shadercache-xros"
# export XRIZER_RUST_ROOT="$PWD/build/toolchains/xrizer-rust"   # built by tools/setup_rust.sh

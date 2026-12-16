#!/usr/bin/env bash
# Copy a PC-built VRChat Unity SDK .vrcw world file into the Vision Pro VRChat app's Documents/Worlds/ folder.
# VRChat automatically loads the newest .vrcw in Documents/Worlds/ on launch.
# Usage:
#   ./tools/push_vrchat_world.sh /path/to/myworld.vrcw [device-udid]
set -euo pipefail

if [ $# -lt 1 ] || [ ! -f "$1" ]; then
    echo "Usage: $0 <path-to-world.vrcw> [device-udid]" >&2
    exit 1
fi

WORLD="$1"
BASE="$(basename "$WORLD")"
case "$BASE" in
    *.vrcw|*.VRCW) ;;
    *)
        echo "Warning: '$BASE' does not end in .vrcw; renaming to '${BASE}.vrcw' on device." >&2
        BASE="${BASE}.vrcw"
        ;;
esac

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ENV_FILE="${VXRT_LOCAL_ENV:-$REPO_DIR/local/env.sh}"
if [ -f "$ENV_FILE" ]; then
    # shellcheck disable=SC1090
    source "$ENV_FILE"
fi

BUNDLE_ID="${XROS_FIXTURE_BUNDLE_ID:-${XROS_BUNDLE_PREFIX:+${XROS_BUNDLE_PREFIX}.VRChat}}"
DEV="${2:-${VXRT_DEVICE_ID:-${XROS_DEVICE:-}}}"

if [ -z "$BUNDLE_ID" ]; then
    echo "Error: Target bundle ID is not set." >&2
    echo "Set XROS_BUNDLE_PREFIX (or XROS_FIXTURE_BUNDLE_ID) in local/env.sh (copy local.example.sh) or your environment." >&2
    exit 1
fi

if [ -z "$DEV" ] || [ "$DEV" = "00000000-0000-0000-0000-000000000000" ]; then
    echo "Error: Vision Pro device UDID is not set." >&2
    echo "Set VXRT_DEVICE_ID in local/env.sh (from 'xcrun devicectl list devices') or pass it as the second argument." >&2
    exit 1
fi

echo "Copying '$WORLD' -> $BUNDLE_ID:Documents/Worlds/$BASE on device $DEV ..."
xcrun devicectl device copy to \
    --device "$DEV" \
    --domain-type appDataContainer \
    --domain-identifier "$BUNDLE_ID" \
    --source "$WORLD" \
    --destination "Documents/Worlds/$BASE"

echo "Done! Launch VRChat on your Vision Pro to boot directly into '$BASE'."

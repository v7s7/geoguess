#!/usr/bin/env bash
# Checks screenshots against what App Store Connect will accept.
#
# Empty is a failure, not a pass. An earlier version of this script only
# validated folders that already had files in them, so a completely empty
# store/ reported "All good" — the one answer it must never give.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail=0
note() { printf '   %-6s %-24s %s\n' "$1" "$2" "${3:-}"; }

check() {
  local dir="$1" want_w="$2" want_h="$3" required="$4"
  printf '\n== %s  (expecting %s x %s)%s\n' \
    "$dir" "$want_w" "$want_h" "$([ "$required" = no ] && echo '  [optional]')"

  shopt -s nullglob
  local files=(store/screenshots/$dir/*.png)
  local count=${#files[@]}

  if [ "$count" -eq 0 ]; then
    if [ "$required" = yes ]; then
      note FAIL "(no files)" "at least 3 screenshots required"
      fail=1
    else
      note skip "(no files)" "not required for this build"
    fi
    return
  fi

  for f in "${files[@]}"; do
    local w h a problems=""
    w=$(sips -g pixelWidth  "$f" 2>/dev/null | awk '/pixelWidth/{print $2}')
    h=$(sips -g pixelHeight "$f" 2>/dev/null | awk '/pixelHeight/{print $2}')
    a=$(sips -g hasAlpha    "$f" 2>/dev/null | awk '/hasAlpha/{print $2}')
    [ "$w" = "$want_w" ] && [ "$h" = "$want_h" ] || problems="$problems size=${w}x${h}"
    [ "$a" = "no" ] || problems="$problems has-alpha"
    if [ -n "$problems" ]; then
      note FAIL "$(basename "$f")" "$problems"; fail=1
    else
      note ok "$(basename "$f")" "${w}x${h}"
    fi
  done

  if [ "$count" -lt 3 ]; then
    note FAIL "(count)" "Apple needs at least 3, found $count"
    fail=1
  fi
}

# iPad screenshots are only demanded while the build declares iPad support.
ipad_required=no
if grep -q 'TARGETED_DEVICE_FAMILY = "1,2"' ios/Runner.xcodeproj/project.pbxproj 2>/dev/null; then
  ipad_required=yes
fi

# App Store Connect shows different slots depending on the app record. A 6.5"
# slot rejects 1290x2796 and wants 1284x2778, so both sets are produced and
# whichever slot the listing actually shows can be filled from them.
check iphone-6.5 1284 2778 yes
check iphone-6.9 1290 2796 yes
check ipad-13    2064 2752 "$ipad_required"

printf '\n'
if [ "$fail" -eq 0 ]; then
  echo "Ready to upload."
else
  echo "Not ready — fix the FAIL lines above."
fi
exit $fail

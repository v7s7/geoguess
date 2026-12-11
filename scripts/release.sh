#!/usr/bin/env bash
#
# GeoGuess Flags — release pipeline.
#
# Takes the working tree from a clean checkout to a build sitting in TestFlight:
# dependencies, static analysis, tests, pods, a version bump, a signed archive,
# and the upload to App Store Connect.
#
#   ./scripts/release.sh                 full run, asks before uploading
#   ./scripts/release.sh --yes           no confirmation prompt
#   ./scripts/release.sh --no-upload     build and verify only
#   ./scripts/release.sh --skip-tests    skip analyze + tests (not advised)
#   ./scripts/release.sh --rules         also run the Firestore rules tests
#   ./scripts/release.sh --deploy-web    also publish privacy/terms to hosting
#   ./scripts/release.sh --no-bump       reuse the current build number
#
# Credentials live in scripts/release.env, which is gitignored. Copy
# release.env.example and fill it in.

set -euo pipefail

# ── Where things are ─────────────────────────────────────────────────────────
readonly ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly IPA_DIR="$ROOT/build/ios/ipa"
readonly CONFIG="$ROOT/scripts/release.env"
cd "$ROOT"

# ── Output ───────────────────────────────────────────────────────────────────
if [[ -t 1 ]]; then
  BOLD=$'\033[1m'; DIM=$'\033[2m'; RED=$'\033[31m'; GRN=$'\033[32m'
  YLW=$'\033[33m'; BLU=$'\033[34m'; RST=$'\033[0m'
else
  BOLD=""; DIM=""; RED=""; GRN=""; YLW=""; BLU=""; RST=""
fi

step()  { printf '\n%s▸ %s%s\n' "$BOLD$BLU" "$*" "$RST"; }
ok()    { printf '  %s✓%s %s\n' "$GRN" "$RST" "$*"; }
warn()  { printf '  %s!%s %s\n' "$YLW" "$RST" "$*"; }
info()  { printf '  %s%s%s\n' "$DIM" "$*" "$RST"; }
die()   { printf '\n%s✗ %s%s\n\n' "$BOLD$RED" "$*" "$RST" >&2; exit 1; }

# ── Flags ────────────────────────────────────────────────────────────────────
ASSUME_YES=0; DO_UPLOAD=1; RUN_TESTS=1; RUN_RULES=0; DEPLOY_WEB=0; BUMP=1
for arg in "$@"; do
  case "$arg" in
    --yes|-y)     ASSUME_YES=1 ;;
    --no-upload)  DO_UPLOAD=0 ;;
    --skip-tests) RUN_TESTS=0 ;;
    --rules)      RUN_RULES=1 ;;
    --deploy-web) DEPLOY_WEB=1 ;;
    --no-bump)    BUMP=0 ;;
    # Prints the header comment and stops at the first line that is not one,
    # so the help text cannot drift out of sync with the block above.
    -h|--help)    awk 'NR>2 && /^#/ {sub(/^# ?/,""); print; next} NR>2 {exit}' \
                    "${BASH_SOURCE[0]}"; exit 0 ;;
    *)            die "Unknown option: $arg (try --help)" ;;
  esac
done

# ─────────────────────────────────────────────────────────────────────────────
step "Preflight"

for tool in flutter xcodebuild xcrun pod python3; do
  command -v "$tool" >/dev/null 2>&1 || die "$tool is not on PATH"
done
ok "toolchain present"

# Loaded even when not uploading: the version step queries App Store Connect
# for the real build number, which needs the same credentials.
if [[ -f "$CONFIG" ]]; then
  # shellcheck source=/dev/null
  source "$CONFIG"
fi

if [[ $DO_UPLOAD -eq 1 ]]; then
  [[ -f "$CONFIG" ]] || die "Missing $CONFIG
  Copy scripts/release.env.example to scripts/release.env and fill it in,
  or pass --no-upload to build without shipping."

  : "${ASC_KEY_ID:?ASC_KEY_ID is not set in scripts/release.env}"
  : "${ASC_ISSUER_ID:?ASC_ISSUER_ID is not set in scripts/release.env}"

  # altool looks here, and nowhere else, unless told otherwise.
  KEY_FILE="$HOME/.appstoreconnect/private_keys/AuthKey_${ASC_KEY_ID}.p8"
  [[ -f "$KEY_FILE" ]] || die "No signing key at $KEY_FILE
  Download the .p8 for key $ASC_KEY_ID from App Store Connect and put it there."
  ok "App Store Connect key $ASC_KEY_ID found"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "Dependencies"
flutter pub get >/dev/null
ok "pub packages resolved"

# ─────────────────────────────────────────────────────────────────────────────
if [[ $RUN_TESTS -eq 1 ]]; then
  step "Static analysis"
  # `flutter analyze` exits non-zero on info-level lints too, and this project
  # carries a couple of hundred of those (mostly deprecated withOpacity). Only
  # errors and warnings should stop a release, so the severity is parsed rather
  # than trusting the exit code.
  analysis="$(flutter analyze lib/ test/ 2>&1 || true)"
  serious="$(printf '%s\n' "$analysis" | grep -cE '^[[:space:]]+(error|warning)' || true)"
  if [[ "$serious" -gt 0 ]]; then
    printf '%s\n' "$analysis" | grep -E '^[[:space:]]+(error|warning)' | head -20
    die "$serious analyzer error(s)/warning(s) — fix before releasing"
  fi
  infos="$(printf '%s\n' "$analysis" | grep -cE '^[[:space:]]+info' || true)"
  ok "0 errors, 0 warnings ${DIM}(${infos} info lints ignored)${RST}"

  step "Tests"
  flutter test >/dev/null || die "Flutter tests failed"
  ok "flutter test passed"
fi

# ─────────────────────────────────────────────────────────────────────────────
if [[ $RUN_RULES -eq 1 ]]; then
  step "Firestore rules"
  command -v firebase >/dev/null 2>&1 || die "firebase CLI not installed"
  # The emulator is a Java process. Homebrew's openjdk is keg-only, so it is
  # not on PATH by default and the emulator fails with a bare "install Java".
  if ! command -v java >/dev/null 2>&1; then
    if [[ -d /opt/homebrew/opt/openjdk/bin ]]; then
      export JAVA_HOME=/opt/homebrew/opt/openjdk
      export PATH="$JAVA_HOME/bin:$PATH"
      info "using keg-only openjdk from Homebrew"
    else
      die "The Firestore emulator needs Java. brew install openjdk"
    fi
  fi
  [[ -d test/rules/node_modules ]] || (cd test/rules && npm install --silent)
  firebase emulators:exec --only firestore --project geo-guess-rules-test \
    "node test/rules/rules.test.mjs" 2>&1 | grep -E "passed,|FAIL" \
    || die "Firestore rules tests failed"
  ok "security rules verified"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "Version"

current="$(grep '^version:' pubspec.yaml | sed 's/version: *//')"
name="${current%%+*}"
build="${current##*+}"

if [[ $BUMP -eq 1 ]]; then
  # pubspec.yaml is not authoritative for the build number. Builds get uploaded
  # from other machines and by hand, and the local file falls behind silently —
  # ours read 3 while App Store Connect was already on 11, so a local +1 was
  # rejected with a 409 after a full archive had been built. Ask Apple what it
  # actually has and take whichever is higher.
  # Before anything else: is this marketing version even ahead of what testers
  # already have? Uploading below the top version succeeds and then never shows
  # up in TestFlight, which looks like a broken upload but is a version problem.
  if [[ -n "${ASC_KEY_ID:-}" && -n "${ASC_ISSUER_ID:-}" ]]; then
    top="$(python3 "$ROOT/scripts/latest_build_number.py" \
      "$ASC_KEY_ID" "$ASC_ISSUER_ID" com.abdulaziz.geoguessflags --check-version 2>/dev/null || echo 0.0.0)"
    if [[ "$top" != "0.0.0" && "$top" != "$name" ]]; then
      # sort -V orders versions properly; if the top one is not ours and sorts
      # last, ours is behind.
      highest_version="$(printf '%s\n%s\n' "$name" "$top" | sort -V | tail -1)"
      if [[ "$highest_version" != "$name" ]]; then
        die "Version $name is behind App Store Connect, which already has $top.
  A build uploaded under $name would be accepted and then stay invisible in
  TestFlight, because testers on $top are on a higher version.
  Set a version above $top in pubspec.yaml and run again."
      fi
    fi
    ok "version $name is at or above App Store Connect's $top"
  fi

  # Branch on the exit code, not the number. A brand-new marketing version has
  # no builds and correctly answers 0; that is a real answer and must not be
  # confused with the query failing.
  remote=0
  queried=0
  if [[ -n "${ASC_KEY_ID:-}" && -n "${ASC_ISSUER_ID:-}" ]]; then
    if remote_out="$(python3 "$ROOT/scripts/latest_build_number.py" \
        "$ASC_KEY_ID" "$ASC_ISSUER_ID" com.abdulaziz.geoguessflags "$name" 2>/dev/null)"; then
      if [[ "$remote_out" =~ ^[0-9]+$ ]]; then
        remote="$remote_out"
        queried=1
      fi
    fi
  fi

  if [[ $queried -eq 1 ]]; then
    if [[ "$remote" -gt 0 ]]; then
      info "App Store Connect has build $remote for $name"
    else
      info "no builds under $name yet — this is its first"
    fi
  elif [[ $DO_UPLOAD -eq 1 ]]; then
    # Guessing costs a full archive: a stale local number is rejected with a 409
    # fifteen minutes from now. Stop while it is still cheap.
    die "Could not reach App Store Connect to check the build number.
  Check the network and the key in scripts/release.env, or pass --no-upload."
  else
    warn "could not reach App Store Connect — using the local number"
  fi

  highest=$(( build > remote ? build : remote ))
  build=$((highest + 1))
  new="${name}+${build}"
  # BSD sed on macOS needs the empty -i argument.
  sed -i '' "s/^version: .*/version: ${new}/" pubspec.yaml
  ok "build number ${current##*+} → ${build}  ${DIM}(version ${name})${RST}"
else
  ok "reusing ${current}"
fi

readonly EXPECTED_BUILD="$build"
readonly EXPECTED_NAME="$name"

# ─────────────────────────────────────────────────────────────────────────────
step "CocoaPods"
# CocoaPods aborts with a Unicode normalization error when the shell is not
# UTF-8, which is the default in a lot of non-interactive environments.
( cd ios && LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 pod install >/dev/null 2>&1 ) \
  || die "pod install failed — rerun manually in ios/ to see why"
ok "pods installed"

# ─────────────────────────────────────────────────────────────────────────────
step "Build"

# A previous run's .ipa in this directory is indistinguishable from a fresh one
# by name alone. Clearing it first means the verification below cannot pass by
# accidentally inspecting a stale artifact.
rm -rf "$IPA_DIR"
info "cleared $IPA_DIR"

flutter build ipa --release \
  --export-options-plist=ios/ExportOptions.plist \
  || die "IPA build failed"

IPA="$(find "$IPA_DIR" -name '*.ipa' -maxdepth 1 2>/dev/null | head -1)"
[[ -n "$IPA" ]] || die "Build reported success but produced no .ipa"
ok "built $(basename "$IPA")  ${DIM}($(du -h "$IPA" | cut -f1))${RST}"

# ─────────────────────────────────────────────────────────────────────────────
step "Verify the artifact"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
unzip -q "$IPA" -d "$work"
plist="$(find "$work/Payload" -maxdepth 2 -name Info.plist | head -1)"
[[ -n "$plist" ]] || die "No Info.plist inside the .ipa"

got_build="$(plutil -extract CFBundleVersion raw -o - "$plist")"
got_name="$(plutil -extract CFBundleShortVersionString raw -o - "$plist")"
got_id="$(plutil -extract CFBundleIdentifier raw -o - "$plist")"

[[ "$got_build" == "$EXPECTED_BUILD" ]] \
  || die "Build number mismatch: .ipa says $got_build, expected $EXPECTED_BUILD"
[[ "$got_name" == "$EXPECTED_NAME" ]] \
  || die "Version mismatch: .ipa says $got_name, expected $EXPECTED_NAME"
ok "$got_id — version $got_name build $got_build"

# Apple requires this from May 2024 for apps using required-reason APIs, and a
# missing one is a rejection after upload rather than a build failure — so it is
# worth catching here, before the wait.
if find "$work/Payload" -maxdepth 2 -name 'PrivacyInfo.xcprivacy' | grep -q .; then
  ok "privacy manifest present"
else
  die "PrivacyInfo.xcprivacy is missing from the bundle — Apple will reject this"
fi

if find "$work/Payload" -maxdepth 3 -type d -name '*.app' \
     -exec test -e '{}/embedded.mobileprovision' ';' -print | grep -q .; then
  ok "provisioning profile embedded"
else
  warn "no embedded provisioning profile — signing may be wrong"
fi

# ─────────────────────────────────────────────────────────────────────────────
if [[ $DEPLOY_WEB -eq 1 ]]; then
  step "Publish privacy policy and terms"
  # Settings links to these. Shipping an app whose policy URL 404s is a
  # rejection, so they go up with the build rather than after it.
  flutter build web --release >/dev/null || die "web build failed"
  firebase deploy --only hosting --project geo-guess-2001 >/dev/null \
    || die "hosting deploy failed"
  for page in privacy terms; do
    code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 \
      "https://geo-guess-2001.web.app/${page}.html")"
    [[ "$code" == "200" ]] || die "${page}.html returned $code after deploy"
    ok "${page}.html live"
  done
fi

# ─────────────────────────────────────────────────────────────────────────────
if [[ $DO_UPLOAD -eq 0 ]]; then
  step "Done"
  ok "built and verified, upload skipped"
  info "$IPA"
  exit 0
fi

step "Upload to App Store Connect"

if [[ $ASSUME_YES -eq 0 ]]; then
  printf '\n  %sThis sends build %s to App Store Connect.%s\n' "$BOLD" "$EXPECTED_BUILD" "$RST"
  printf '  A build cannot be deleted once uploaded, only expired.\n\n'
  read -r -p "  Continue? [y/N] " reply
  [[ "$reply" =~ ^[Yy]$ ]] || { warn "cancelled — the .ipa is still at $IPA"; exit 0; }
fi

info "uploading, this usually takes a few minutes…"
if xcrun altool --upload-app \
     --file "$IPA" \
     --type ios \
     --apiKey "$ASC_KEY_ID" \
     --apiIssuer "$ASC_ISSUER_ID" 2>&1 | tee /tmp/geoguess-upload.log
then
  ok "upload accepted by Apple"
else
  die "Upload failed — full output in /tmp/geoguess-upload.log"
fi

# ─────────────────────────────────────────────────────────────────────────────
step "Done"
ok "version $EXPECTED_NAME build $EXPECTED_BUILD is with Apple"
cat <<EOF

  ${DIM}Apple now processes the build. That takes anywhere from a few minutes
  to about an hour, and it can still fail during processing even though the
  upload succeeded — watch for an email.

  Then in App Store Connect: TestFlight → assign the build to a tester group.
  A build with new features may need Beta App Review before external testers
  can install it; internal testers get it as soon as processing finishes.${RST}

EOF

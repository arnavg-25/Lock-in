#!/usr/bin/env bash
# Build Deadbolt, then capture screenshots on the two reference simulators.
#
#   tools/screenshots.sh                # Home + every Design Lab section
#   tools/screenshots.sh home vault     # only these shots
#
# Shots are named <device>-<shot>.png in screenshots/.
# Creates the "Deadbolt SE" (iPhone SE 3rd gen) and "Deadbolt 16 Pro Max"
# simulators on first run, using the newest installed iOS runtime.
set -euo pipefail

cd "$(dirname "$0")/.."
BUNDLE=app.deadbolt.Deadbolt
DERIVED=build/DerivedData
OUT=screenshots
mkdir -p "$OUT"

SHOTS=("$@")
if [ ${#SHOTS[@]} -eq 0 ]; then
  SHOTS=(home stats catalog length lockin locked broken completed picker rapidFire trueFalse match lockPick combination ledger breakresult flaps vault cards buttons icons type palette)
fi

runtime=$(xcrun simctl list runtimes -j | /usr/bin/python3 -c '
import json,sys
rs=[r for r in json.load(sys.stdin)["runtimes"] if r["platform"]=="iOS" and r["isAvailable"]]
print(sorted(rs,key=lambda r:[int(x) for x in r["version"].split(".")])[-1]["identifier"])')

udid_for() { # name devicetype
  local id
  id=$(xcrun simctl list devices available -j | /usr/bin/python3 -c "
import json,sys
for devs in json.load(sys.stdin)['devices'].values():
    for d in devs:
        if d['name']=='$1': print(d['udid']); raise SystemExit")
  if [ -z "$id" ]; then id=$(xcrun simctl create "$1" "$2" "$runtime"); fi
  echo "$id"
}

SE=$(udid_for "Deadbolt SE" com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation)
MAX=$(udid_for "Deadbolt 16 Pro Max" com.apple.CoreSimulator.SimDeviceType.iPhone-16-Pro-Max)

xcodebuild -project Deadbolt.xcodeproj -scheme Deadbolt -configuration Debug \
  -destination "id=$MAX" -derivedDataPath "$DERIVED" build -quiet
APP="$DERIVED/Build/Products/Debug-iphonesimulator/Deadbolt.app"

for pair in "se:$SE" "promax:$MAX"; do
  label=${pair%%:*}; udid=${pair#*:}
  xcrun simctl boot "$udid" 2>/dev/null || true
  xcrun simctl bootstatus "$udid" -b >/dev/null
  xcrun simctl ui "$udid" appearance dark
  # Clean status bar for screenshots.
  xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged \
    --batteryLevel 100 --cellularBars 4 --wifiBars 3 >/dev/null 2>&1 || true
  xcrun simctl install "$udid" "$APP"
  # Warm launch once: the first cold start after install is slow.
  xcrun simctl launch "$udid" "$BUNDLE" >/dev/null; sleep 4
  for name in "${SHOTS[@]}"; do
    xcrun simctl terminate "$udid" "$BUNDLE" 2>/dev/null || true
    # A "-light" suffix captures the same shot in Light appearance.
    # An "-ax" suffix captures it at the largest accessibility text size.
    shot=${name%-ax}
    if [ "$shot" != "$name" ]; then xcrun simctl ui "$udid" content_size accessibility-extra-extra-extra-large; else xcrun simctl ui "$udid" content_size large; fi
    base=$shot
    shot=${base%-light}
    if [ "$shot" != "$base" ]; then xcrun simctl ui "$udid" appearance light; else xcrun simctl ui "$udid" appearance dark; fi
    # -fixture: in-memory store with sample courses and one session today.
    # -simulateLock: stands in for Guided Access (the simulator has none).
    case "$shot" in
      home)      xcrun simctl launch "$udid" "$BUNDLE" -fixture >/dev/null; sleep 2 ;;
      length)    xcrun simctl launch "$udid" "$BUNDLE" -fixture -showLength >/dev/null; sleep 2 ;;
      onboarding) xcrun simctl launch "$udid" "$BUNDLE" -fixture -onboarding >/dev/null; sleep 2 ;;
      onboarding[1-3]) xcrun simctl launch "$udid" "$BUNDLE" -fixture -onboarding -onboardingStep "${shot#onboarding}" >/dev/null; sleep 2 ;;
      settings)  xcrun simctl launch "$udid" "$BUNDLE" -fixture -showSettings >/dev/null; sleep 2 ;;
      stats)     xcrun simctl launch "$udid" "$BUNDLE" -fixture -stats >/dev/null; sleep 2 ;;
      catalog)   xcrun simctl launch "$udid" "$BUNDLE" -fixture -catalog >/dev/null; sleep 2 ;;
      lockin)    xcrun simctl launch "$udid" "$BUNDLE" -fixture -dropSlip >/dev/null; sleep 6 ;;
      locked)    xcrun simctl launch "$udid" "$BUNDLE" -fixture -simulateLock -dropSlip >/dev/null; sleep 9 ;;
      broken)    xcrun simctl launch "$udid" "$BUNDLE" -fixture -simulateLock -breakAfter 5 -dropSlip >/dev/null; sleep 11 ;;
      completed) xcrun simctl launch "$udid" "$BUNDLE" -fixture -simulateLock -sessionSeconds 6 -dropSlip >/dev/null; sleep 13 ;;
      picker|rapidFire|trueFalse|match|lockPick|combination|ledger)
                 xcrun simctl launch "$udid" "$BUNDLE" -fixture -simulateLock -dropSlip -breakGame "$shot" >/dev/null; sleep 11 ;;
      breakresult) xcrun simctl launch "$udid" "$BUNDLE" -fixture -simulateLock -dropSlip -breakGame ledger -breakResult >/dev/null; sleep 11 ;;
      juice)     xcrun simctl launch "$udid" "$BUNDLE" -designLab juice >/dev/null; sleep 3 ;;
      *)         xcrun simctl launch "$udid" "$BUNDLE" -designLab "$shot" >/dev/null ;;
    esac
    sleep 2.5
    xcrun simctl io "$udid" screenshot --type=png "$OUT/$label-$name.png" >/dev/null 2>&1
    echo "captured $OUT/$label-$name.png"
  done
done

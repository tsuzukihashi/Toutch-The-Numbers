#!/bin/bash
# ストア用の生スクショを UI テスト（TouchTheNumbersUITests/StoreScreenshotTests）で撮る。
#
#   scripts/store/capture_shots.sh iphone|ipad|duo [...]
#
# 出力: fastlane/store_refresh/raw/<端末>/ja/<名前>.png（git には入れない）
#
# - fastlane snapshot は使わない。シミュレータを起動し直すので、
#   開いてある iPhone Duo が畳まれる。既にある端末に test-without-building を当てる
# - 撮る区間は sim_lock.sh で囲む（他のアプリの撮影と同時に走らせない）
# - シミュレータは作らない・消さない・閉じない
set -uo pipefail
cd "$(dirname "$0")/../.."

BUNDLE=com.tsuzuki817.TouchTheNumbers
LOCK="$HOME/.claude/skills/store-screenshot-studio/scripts/sim_lock.sh"
DD="${DD:-/tmp/store-refresh-dd/$BUNDLE}"
OUT_ROOT=fastlane/store_refresh/raw

udid_for() {
  case "$1" in
    iphone) echo F0148787-7A8D-4ECF-A41B-4A10B0E13FCC ;;
    ipad) echo A7C4152D-060E-43F5-97CB-5D8FE429A0DF ;;
    duo) echo 0693A80C-179B-4298-8B6C-2DC8CE4C4459 ;;
    *) echo "" ;;
  esac
}

want_for() {
  case "$1" in
    iphone) echo 1320x2868 ;;
    ipad) echo 2064x2752 ;;
    duo) echo 2853x2007 ;;
  esac
}

XCTESTRUN="$(ls "$DD"/Build/Products/*.xctestrun 2>/dev/null | head -1)"
if [ -z "$XCTESTRUN" ]; then
  echo "テスト用のビルドを作ります…" >&2
  xcodebuild build-for-testing -project TouchTheNumbers.xcodeproj -scheme TouchTheNumbers \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" \
    -packageCachePath "$DD/pkgcache" -clonedSourcePackagesDirPath "$DD/spm" > "$DD-build-for-testing.log" 2>&1 \
    || { echo "ビルド失敗: $DD-build-for-testing.log" >&2; exit 1; }
  XCTESTRUN="$(ls "$DD"/Build/Products/*.xctestrun | head -1)"
fi

"$LOCK" acquire "$BUNDLE"
trap '"$LOCK" release "$BUNDLE"' EXIT

fail=0
for device in "$@"; do
  udid="$(udid_for "$device")"
  [ -n "$udid" ] || { echo "端末は iphone / ipad / duo のどれか: $device" >&2; exit 1; }
  echo "=== ${device} (${udid}) ==="
  xcrun simctl boot "$udid" >/dev/null 2>&1 || true
  xcrun simctl bootstatus "$udid" -b >/dev/null 2>&1
  xcrun simctl status_bar "$udid" override --time "9:41" --dataNetwork wifi --wifiMode active \
    --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100 \
    >/dev/null 2>&1 || true
  "$LOCK" touch "$BUNDLE"

  result="$DD/shots-${device}.xcresult"
  rm -rf "$result"
  xcodebuild test-without-building -xctestrun "$XCTESTRUN" \
    -destination "platform=iOS Simulator,id=$udid" -parallel-testing-enabled NO \
    -only-testing:TouchTheNumbersUITests/StoreScreenshotTests/testStoreScreenshots \
    -resultBundlePath "$result" > "$DD-test-${device}.log" 2>&1
  code=$?
  attach="$DD/attach-${device}"
  rm -rf "$attach" && mkdir -p "$attach"
  xcrun xcresulttool export attachments --path "$result" --output-path "$attach" >/dev/null 2>&1
  out="$OUT_ROOT/$device/ja"
  rm -rf "$out" && mkdir -p "$out"
  python3 scripts/store/pick_screens.py "$attach" "$out" "$(want_for "$device")" || fail=1
  [ "$code" -eq 0 ] || { echo "テストが失敗: $DD-test-${device}.log" >&2; fail=1; }
done
exit "$fail"

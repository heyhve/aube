#!/usr/bin/env bash
# Build a universal ad hoc-signed early beta. This is not a notarized distribution build.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
version="$(cat RELEASE_VERSION)"
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Invalid RELEASE_VERSION: $version" >&2
  exit 1
fi

out="${1:-$root/dist}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/aube-release.XXXXXX")"
mount="$work/mount"
mounted=0
cleanup() {
  if [[ "$mounted" == 1 ]]; then
    hdiutil detach "$mount" -quiet || true
  fi
  rm -rf "$work"
}
trap cleanup EXIT

# Assert Finder has a real, decodable app icon instead of the generic placeholder.
verify_app_icon() {
  local bundle="$1" icon_name icon_path
  icon_name="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIconFile' "$bundle/Contents/Info.plist")"
  case "$icon_name" in
    AppIcon|AppIcon.icns) ;;
    *) echo "Unexpected bundle icon: $icon_name" >&2; return 1 ;;
  esac
  icon_path="$bundle/Contents/Resources/AppIcon.icns"
  test -s "$icon_path"
  sips -g format "$icon_path" | grep -Eq 'format: icns$'
}

xcodebuild -project Aube.xcodeproj -scheme Aube -configuration Release \
  -destination 'platform=macOS' -derivedDataPath "$work/build" \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="-" \
  MARKETING_VERSION="$version" build

app="$work/build/Build/Products/Release/Aube.app"
test -x "$app/Contents/MacOS/Aube"
lipo "$app/Contents/MacOS/Aube" -verify_arch arm64 x86_64
codesign --verify --deep --strict --verbose=2 "$app"
verify_app_icon "$app"
test "$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")" = "$version"
test "$(/usr/libexec/PlistBuddy -c 'Print LSMinimumSystemVersion' "$app/Contents/Info.plist")" = "14.0"

mkdir -p "$work/staging" "$mount"
ditto "$app" "$work/staging/Aube.app"
ln -s /Applications "$work/staging/Applications"

asset="Aube-$version-universal.dmg"
hdiutil create -volname Aube -srcfolder "$work/staging" -fs HFS+ \
  -format UDZO -ov "$out/$asset"
hdiutil verify "$out/$asset"
hdiutil attach "$out/$asset" -readonly -nobrowse -mountpoint "$mount"
mounted=1
test -x "$mount/Aube.app/Contents/MacOS/Aube"
test -L "$mount/Applications"
test "$(readlink "$mount/Applications")" = "/Applications"
lipo "$mount/Aube.app/Contents/MacOS/Aube" -verify_arch arm64 x86_64
codesign --verify --deep --strict --verbose=2 "$mount/Aube.app"
verify_app_icon "$mount/Aube.app"
cmp "$app/Contents/Resources/AppIcon.icns" "$mount/Aube.app/Contents/Resources/AppIcon.icns"
hdiutil detach "$mount"
mounted=0

(cd "$out" && shasum -a 256 "$asset" > "$asset.sha256" && shasum -a 256 -c "$asset.sha256")
echo "Verified: $out/$asset (arm64 + x86_64, ad hoc signed, not notarized)"

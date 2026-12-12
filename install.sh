#!/bin/sh
# ToDo o'rnatgichi / installer
#   curl -fsSL https://raw.githubusercontent.com/Jasmina-coco/ToDo/main/install.sh | sh
#
# Downloads the latest ToDo.dmg from GitHub Releases, checks its SHA-256, copies ToDo.app into
# /Applications (or ~/Applications if that is not writable) and opens it. Your tasks are kept.
set -e

repo="Jasmina-coco/ToDo"
base="https://github.com/$repo/releases/latest/download"
tmp=$(mktemp -d)
mnt="$tmp/mnt"
cleanup() { hdiutil detach "$mnt" -quiet 2>/dev/null || true; rm -rf "$tmp"; }
trap cleanup EXIT

say() { printf '\033[1;35m▸\033[0m %s\n' "$1"; }

[ "$(uname -s)" = "Darwin" ] || { echo "ToDo faqat macOS uchun / macOS only"; exit 1; }
major=$(sw_vers -productVersion | cut -d. -f1)
[ "$major" -ge 15 ] || { echo "macOS 15 yoki yangisi kerak / macOS 15+ required"; exit 1; }

say "ToDo yuklab olinmoqda… / Downloading…"
curl -fL --progress-bar "$base/ToDo.dmg" -o "$tmp/ToDo.dmg"
curl -fsSL "$base/ToDo.dmg.sha256" -o "$tmp/ToDo.dmg.sha256"

say "Fayl tekshirilmoqda… / Verifying…"
want=$(cut -d' ' -f1 "$tmp/ToDo.dmg.sha256")
have=$(shasum -a 256 "$tmp/ToDo.dmg" | cut -d' ' -f1)
[ "$want" = "$have" ] || { echo "Fayl buzilgan, qayta urinib ko'ring / Checksum mismatch"; exit 1; }

dest=/Applications
[ -w "$dest" ] || { dest="$HOME/Applications"; mkdir -p "$dest"; }

if pgrep -x ToDo >/dev/null 2>&1; then
  say "Ochiq ToDo yopilmoqda… / Quitting the running ToDo…"
  osascript -e 'quit app "ToDo"' >/dev/null 2>&1 || true
  sleep 2
fi

say "O'rnatilmoqda: $dest/ToDo.app / Installing…"
mkdir -p "$mnt"
hdiutil attach "$tmp/ToDo.dmg" -nobrowse -readonly -mountpoint "$mnt" -quiet
rm -rf "$dest/ToDo.app"
ditto "$mnt/ToDo.app" "$dest/ToDo.app"
xattr -dr com.apple.quarantine "$dest/ToDo.app" 2>/dev/null || true

say "Tayyor! ToDo ochilmoqda. / Done! Opening ToDo."
open "$dest/ToDo.app"

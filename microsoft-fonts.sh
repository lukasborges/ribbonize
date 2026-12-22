#!/usr/bin/env bash
# Optional: installs, for the current user, the Microsoft fonts that Word documents
# usually use (Calibri, Cambria, Arial, Times New Roman, Verdana, Tahoma...).
#
#   ./microsoft-fonts.sh
#
# The fonts may not be redistributed, so the script downloads the original installers
# from the corefonts and mscorefonts2 projects (SourceForge), checks the SHA-256 of
# each one and extracts only the fonts into ~/.local/share/fonts/msttcore. No sudo.
# To remove: rm -r ~/.local/share/fonts/msttcore && fc-cache -f
set -euo pipefail

fonts_dir="${FONTS_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/fonts/msttcore}"
if [ -n "${DOWNLOAD_DIR:-}" ]; then
  download_dir="$DOWNLOAD_DIR"
else
  download_dir="$(mktemp -d)"
  trap 'rm -rf "$download_dir"' EXIT
fi
corefonts_mirror=https://downloads.sourceforge.net/corefonts
mscorefonts2_mirror=https://downloads.sourceforge.net/mscorefonts2

# file|mirror|sha256
installers="
andale32.exe|$corefonts_mirror|0524fe42951adc3a7eb870e32f0920313c71f170c859b5f770d82b4ee111e970
arialb32.exe|$corefonts_mirror|a425f0ffb6a1a5ede5b979ed6177f4f4f4fdef6ae7c302a7b7720ef332fec0a8
comic32.exe|$corefonts_mirror|9c6df3feefde26d4e41d4a4fe5db2a89f9123a772594d7f59afd062625cd204e
courie32.exe|$corefonts_mirror|bb511d861655dde879ae552eb86b134d6fae67cb58502e6ff73ec5d9151f3384
georgi32.exe|$corefonts_mirror|2c2c7dcda6606ea5cf08918fb7cd3f3359e9e84338dc690013f20cd42e930301
impact32.exe|$corefonts_mirror|6061ef3b7401d9642f5dfdb5f2b376aa14663f6275e60a51207ad4facf2fccfb
webdin32.exe|$corefonts_mirror|64595b5abc1080fba8610c5c34fab5863408e806aafe84653ca8575bed17d75a
wd97vwr32.exe|$corefonts_mirror|f61126a6d17b2d126a7f31b142504dce4934f7989c55f1c13c6477b3fe80b3d2
EUupdate.EXE|$mscorefonts2_mirror|464dd2cd5f09f489f9ac86ea7790b7b8548fc4e46d9f889b68d2cdce47e09ea8
PowerPointViewer.exe|$mscorefonts2_mirror|c4e753548d3092ffd7dd3849105e0a26d9b5a1afe46e6e667fe7c6887893701f
"

fail() {
  echo "$1" >&2
  exit 1
}

has_checksum() {
  [ -f "$1" ] && echo "$2  $1" | sha256sum --check --status
}

# Some installers keep the fonts inside another .cab.
extract_fonts() {
  local installer="$1" work_dir
  work_dir="$(mktemp -d)"
  case "$(basename "$installer")" in
    wd97vwr32.exe) cabextract -q --lowercase -F viewer1.cab -d "$work_dir" "$installer"; installer="$work_dir/viewer1.cab" ;;
    PowerPointViewer.exe) cabextract -q --lowercase -F ppviewer.cab -d "$work_dir" "$installer"; installer="$work_dir/ppviewer.cab" ;;
  esac
  cabextract -q --lowercase -F '*.tt[fc]' -d "$fonts_dir" "$installer"
  rm -rf "$work_dir"
}

command -v cabextract >/dev/null ||
  fail "cabextract is missing. Install it with: sudo dnf install cabextract (or sudo apt install cabextract)"
command -v curl >/dev/null || fail "curl is missing."

mkdir -p "$fonts_dir" "$download_dir"
while IFS='|' read -r file mirror checksum; do
  [ -n "$file" ] || continue
  target="$download_dir/$file"
  if ! has_checksum "$target" "$checksum"; then
    echo "Downloading $file"
    curl -fsSL --retry 3 -o "$target" "$mirror/$file"
    has_checksum "$target" "$checksum" || fail "$file does not match the expected SHA-256; nothing was installed from it."
  fi
  extract_fonts "$target"
done <<< "$installers"

fc-cache -f "$fonts_dir"
echo "Fonts installed in $fonts_dir: $(find "$fonts_dir" -name '*.tt[fc]' | wc -l) files"

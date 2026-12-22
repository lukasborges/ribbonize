#!/usr/bin/env bash
# Optional: applies the Ribbon look for every user and every way of opening LibreOffice
# (including from a terminal), without needing the extension's Enable button.
#
#   sudo ./system-hook.sh install
#   sudo ./system-hook.sh remove
#
# LibreOffice's soffice script sources program/ooenv, when present, before starting
# the program. This script writes the theme variables there and copies the theme to
# /usr/share/themes. A LibreOffice update keeps the ooenv file, because no package
# owns it.
set -euo pipefail

repo_dir="$(cd "$(dirname "$0")" && pwd)"
system_theme_dir=/usr/share/themes/Ribbonize
ooenv_marker="# Ribbonize: system hook"

lo_program_dir() {
  local soffice candidate
  if [ -n "${LO_PROGRAM_DIR:-}" ]; then
    echo "$LO_PROGRAM_DIR"
    return
  fi
  if soffice="$(command -v soffice)"; then
    dirname "$(readlink -f "$soffice")"
    return
  fi
  for candidate in /usr/lib64/libreoffice/program /usr/lib/libreoffice/program /opt/libreoffice*/program; do
    if [ -f "$candidate/soffice" ]; then
      echo "$candidate"
      return
    fi
  done
  return 1
}

fail() {
  echo "$1" >&2
  exit 1
}

install_hook() {
  local program_dir="$1" ooenv="$1/ooenv"
  grep -q 'ooenv' "$program_dir/soffice" ||
    fail "This LibreOffice does not read program/ooenv; use the extension's Enable button instead."
  if [ -e "$ooenv" ] && ! grep -qF "$ooenv_marker" "$ooenv"; then
    fail "$ooenv already exists and is not Ribbonize's; nothing was changed."
  fi

  rm -rf "$system_theme_dir"
  cp -r "$repo_dir/theme/Ribbonize" "$system_theme_dir"
  { echo "$ooenv_marker"; cat "$repo_dir/extension/launcher/ribbonize-env.sh"; } > "$ooenv"
  chmod 644 "$ooenv"
  echo "Theme: $system_theme_dir"
  echo "Hook:  $ooenv"
}

remove_hook() {
  local ooenv="$1/ooenv"
  if [ -e "$ooenv" ]; then
    grep -qF "$ooenv_marker" "$ooenv" || fail "$ooenv is not Ribbonize's; nothing was changed."
    rm -f "$ooenv"
    echo "Removed: $ooenv"
  fi
  if [ -d "$system_theme_dir" ]; then
    rm -rf "$system_theme_dir"
    echo "Removed: $system_theme_dir"
  fi
}

[ "$(id -u)" -eq 0 ] || fail "Run with sudo: sudo $0 ${1:-install}"
program_dir="$(lo_program_dir)" || fail "LibreOffice not found; set LO_PROGRAM_DIR=/path/to/program."

case "${1:-}" in
  install) install_hook "$program_dir" ;;
  remove) remove_hook "$program_dir" ;;
  *) fail "Usage: sudo $0 install|remove" ;;
esac

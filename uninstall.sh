#!/usr/bin/env bash
# Remove the symlinks created by install.sh from $HOME.
# Files that were backed up during installation stay in .backups/.
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PACKAGES=(
  btop
  fastfetch
  gsimplecal
  gtk
  kitty
  mimeapps
  networkmanager-dmenu
  nvim
  pavucontrol
  picom
  qtile
  rofi
  scripts
  wallpapers
  zsh
)

[[ $EUID -ne 0 ]] || { echo "run as your normal user" >&2; exit 1; }
command -v stow >/dev/null || { echo "stow not installed" >&2; exit 1; }

cd "$REPO_DIR"
stow -D -v -t "$HOME" "${PACKAGES[@]}"

cat <<EOF

Removed the stow symlinks. Anything that was moved to .backups/ during
installation is still there and can be restored manually.
EOF

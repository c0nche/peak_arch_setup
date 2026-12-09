#!/usr/bin/env bash
# Bootstrap the peak_arch_setup dotfiles on a fresh Arch Linux machine.
#
# What it does:
#   1. installs the packages listed in deps/pacman.txt
#   2. installs the AUR packages listed in deps/aur.txt (if yay/paru exists)
#   3. backs up conflicting files into .backups/<timestamp>/
#   4. stows every package into $HOME
#   5. applies the GTK theme, creates ~/.xinitrc, sets up Oh My Zsh
#
# Run it as your normal user (it calls sudo itself):
#   ./install.sh          # interactive
#   ./install.sh --yes    # assume yes for prompts
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$REPO_DIR/.backups"
STAMP="$(date +%Y%m%d-%H%M%S)"
ASSUME_YES=0

# Stow packages that live in this repo. Repo-only directories (docs/, deps/)
# are intentionally not listed.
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

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<EOF
Usage: ${0##*/} [options]

Options:
  -y, --yes   Assume yes for prompts (does not skip package installation)
  -h, --help  Show this help

Installs the packages from deps/pacman.txt and deps/aur.txt, then symlinks
the configuration packages into \$HOME with GNU Stow.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -y|--yes) ASSUME_YES=1 ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
  shift
done

[[ $EUID -ne 0 ]] || die "run this as your normal user, not root"
[[ "$REPO_DIR" != "/" ]] || die "refusing to run from /"
command -v pacman >/dev/null || die "pacman not found; this script is for Arch Linux"
command -v stow >/dev/null || die "stow not found; install the 'stow' package first"

cd "$REPO_DIR"

# ---------------------------------------------------------------------------
# Packages
# ---------------------------------------------------------------------------
read_pkg_list() {
  local file=$1
  [[ -f "$file" ]] || return 0
  sed -e 's/#.*//' "$file" | awk 'NF { print $1 }'
}

mapfile -t PACMAN_PKGS < <(read_pkg_list deps/pacman.txt)
if ((${#PACMAN_PKGS[@]})); then
  info "Installing ${#PACMAN_PKGS[@]} official packages"
  sudo -v
  sudo pacman -S --needed --noconfirm "${PACMAN_PKGS[@]}"
else
  warn "deps/pacman.txt is empty or missing; skipping pacman"
fi

mapfile -t AUR_PKGS < <(read_pkg_list deps/aur.txt)
if ((${#AUR_PKGS[@]})); then
  if command -v yay >/dev/null; then
    AUR_HELPER=yay
  elif command -v paru >/dev/null; then
    AUR_HELPER=paru
  else
    AUR_HELPER=""
  fi

  if [[ -n "$AUR_HELPER" ]]; then
    info "Installing ${#AUR_PKGS[@]} AUR packages with $AUR_HELPER"
    "$AUR_HELPER" -S --needed --noconfirm "${AUR_PKGS[@]}"
  else
    warn "no AUR helper found (yay/paru); install these manually:"
    printf '  %s\n' "${AUR_PKGS[@]}"
  fi
else
  info "No AUR packages listed"
fi

# NetworkManager is the network backend used by the bar widget and config.
if systemctl list-unit-files NetworkManager.service >/dev/null 2>&1; then
  sudo systemctl enable --now NetworkManager
fi

# ---------------------------------------------------------------------------
# Backup anything that would make stow abort
# ---------------------------------------------------------------------------
backup_conflicts() {
  local pkg src rel target real dest moved=0
  for pkg in "${PACKAGES[@]}"; do
    [[ -d "$pkg" ]] || continue
    while IFS= read -r -d '' src; do
      rel="${src#"$pkg"/}"
      target="$HOME/$rel"
      if [[ ! -e "$target" && ! -L "$target" ]]; then
        continue
      fi
      # Already a symlink into this repo: stow owns it, nothing to do.
      real="$(readlink -f -- "$target" 2>/dev/null || true)"
      if [[ -n "$real" && "$real" == "$REPO_DIR"/* ]]; then
        continue
      fi
      dest="$BACKUP_DIR/$STAMP/$rel"
      mkdir -p -- "$(dirname -- "$dest")"
      mv -- "$target" "$dest"
      info "backed up ${target/#$HOME/~} -> ${dest#"$REPO_DIR"/}"
      moved=1
    done < <(find "$pkg" -type f -print0)
  done
  if ((moved)); then
    info "Old files saved in $BACKUP_DIR/$STAMP"
  fi
}
backup_conflicts

info "Stowing packages into $HOME"
stow -v -t "$HOME" "${PACKAGES[@]}"

# ---------------------------------------------------------------------------
# Post-install setup
# ---------------------------------------------------------------------------
if command -v gsettings >/dev/null; then
  gsettings set org.gnome.desktop.interface gtk-theme 'Materia-dark-compact' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
fi

if [[ ! -e "$HOME/.xinitrc" ]]; then
  printf '#!/bin/sh\nexec qtile start\n' > "$HOME/.xinitrc"
  chmod +x "$HOME/.xinitrc"
  info "Created ~/.xinitrc (run 'startx' to launch Qtile)"
else
  info "~/.xinitrc already exists; leaving it untouched"
fi

install_omz() {
  local zsh_dir="$HOME/.oh-my-zsh"
  local custom="$zsh_dir/custom/plugins"
  local name url dest

  if [[ ! -d "$zsh_dir" ]]; then
    info "Cloning Oh My Zsh"
    git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$zsh_dir"
  fi
  mkdir -p "$custom"

  while read -r name url; do
    dest="$custom/$name"
    [[ -e "$dest" || -L "$dest" ]] && continue
    if [[ -d "/usr/share/zsh/plugins/$name" ]]; then
      ln -s "/usr/share/zsh/plugins/$name" "$dest"
    else
      git clone --depth=1 "$url" "$dest"
    fi
  done <<'EOF'
zsh-autosuggestions https://github.com/zsh-users/zsh-autosuggestions
zsh-syntax-highlighting https://github.com/zsh-users/zsh-syntax-highlighting
you-should-use https://github.com/MichaelAquilina/zsh-you-should-use
EOF
}
install_omz

if [[ "${SHELL:-}" != */zsh ]]; then
  answer=""
  if ((ASSUME_YES)); then
    answer="y"
  elif [[ -t 0 ]]; then
    read -rp "Set zsh as your default shell? [Y/n] " answer || answer="n"
  else
    info "Not a TTY; leaving the default shell unchanged"
  fi
  case "${answer:-n}" in
    [Yy]*) chsh -s /usr/bin/zsh || warn "chsh failed; run 'chsh -s /usr/bin/zsh' manually" ;;
    *) info "Leaving the default shell unchanged" ;;
  esac
fi

info "Install complete"

cat <<EOF

Next steps:
  1. Log out and start Qtile with 'startx' (or choose the Qtile X11 session
     in your display manager).
  2. First 'nvim' launch downloads the AstroNvim plugins.
  3. Git identity is not managed by this repo; set it with:
       git config --global user.name  "Your Name"
       git config --global user.email "you@example.com"
  4. Optional extras: zen-browser-bin (mimeapps), yazi flavors ('ya pkg add').
EOF

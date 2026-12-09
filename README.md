![screen](docs/screen_show.png)

# peak_arch_setup

Personal Arch Linux rice: **Qtile on X11**, managed with GNU Stow.

Every top-level directory except `docs/` and `deps/` is a Stow **package**: its
contents mirror the paths they should have in `$HOME`. `install.sh` and
`uninstall.sh` are repo tooling, not packages. The setup is X11-only.

## Quick start

```sh
sudo pacman -S --needed git stow
git clone https://github.com/c0nche/peak_arch_setup.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

`install.sh` will:

1. install everything in `deps/pacman.txt`;
2. install `deps/aur.txt` with `yay`/`paru` if one is available (otherwise it
   prints the list);
3. enable NetworkManager;
4. back up conflicting files to `.backups/<timestamp>/`;
5. stow every package into `$HOME`;
6. apply the GTK theme and dark colour scheme;
7. create `~/.xinitrc` **if missing** (`exec qtile start`);
8. install Oh My Zsh and the three plugins from `.zshrc`;
9. optionally set zsh as the login shell.

Then log out and run `startx`, or pick the **Qtile** X11 session in your display
manager. On first login `qtile/autostart.sh` starts picom, sets the `us,ru`
keyboard layout, arms `xss-lock` and starts the idle inhibitor.

## Prerequisites

- Arch Linux with a working Xorg + GPU driver (this is an X11 setup).
- NetworkManager (`install.sh` enables it).
- PipeWire (or PulseAudio) for the volume widgets.
- A user with `sudo`; do not run `install.sh` as root.
- Optional: `yay` or `paru` for the AUR packages.
- Optional: `zen-browser-bin` — `mimeapps.list` uses `zen.desktop` as the
  default browser.

## Manual installation

If you prefer not to run the script:

```sh
# 1. Official packages
sed -e 's/#.*//' deps/pacman.txt | xargs sudo pacman -S --needed

# 2. AUR packages
yay -S --needed rofi-power-menu python-pulsectl-asyncio zsh-you-should-use

# 3. Stow (always pass -t "$HOME"; target is not inferred from clone location)
sudo systemctl enable --now NetworkManager
stow -n -v -t "$HOME" btop fastfetch gsimplecal gtk kitty mimeapps \
  networkmanager-dmenu nvim pavucontrol picom qtile rofi scripts \
  wallpapers zsh
# drop -n once the dry run looks right

# 4. GTK theme (the settings.ini files are a fallback; gsettings is authoritative)
gsettings set org.gnome.desktop.interface gtk-theme 'Materia-dark-compact'
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'

# 5. X session (only if you use startx)
printf '#!/bin/sh\nexec qtile start\n' > ~/.xinitrc && chmod +x ~/.xinitrc
```

### Oh My Zsh

`.zshrc` expects Oh My Zsh plus `zsh-autosuggestions`,
`zsh-syntax-highlighting` and `you-should-use`. `install.sh` sets this up; the
manual equivalent is:

```sh
git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git ~/.oh-my-zsh
mkdir -p ~/.oh-my-zsh/custom/plugins
ln -s /usr/share/zsh/plugins/zsh-autosuggestions ~/.oh-my-zsh/custom/plugins/
ln -s /usr/share/zsh/plugins/zsh-syntax-highlighting ~/.oh-my-zsh/custom/plugins/
ln -s /usr/share/zsh/plugins/you-should-use ~/.oh-my-zsh/custom/plugins/
chsh -s /usr/bin/zsh
```

(The symlinks only work if the matching package is installed; otherwise
`git clone` the plugin repositories directly into `custom/plugins`.)

## Packages

| Package | Manages |
| --- | --- |
| `qtile` | Qtile config, autostart, bar icon |
| `kitty` | Terminal config + theme |
| `nvim` | AstroNvim config |
| `rofi` | Launcher config + vendored `lb.rasi` theme |
| `picom` | Compositor config |
| `fastfetch` | Fetch config |
| `btop` | System monitor config + Gotham theme |
| `networkmanager-dmenu` | Network menu config |
| `gsimplecal` | Calendar config |
| `gtk` | GTK 3/4 `settings.ini` |
| `mimeapps` | Default applications |
| `pavucontrol` | Pavucontrol window config |
| `zsh` | `.zshrc` |
| `scripts` | `~/.local/bin/{blur-lock,layout-toggle,idle-inhibit}` |
| `wallpapers` | `~/.local/share/wallpapers/hatsune-miku-1920x1080-22725.jpg` |

`deps/` holds the package manifests and `docs/` holds the screenshots; neither
is stowed.

## First run checklist

1. **GTK theme** — `install.sh` runs `gsettings`; if you stowed manually, run
   the two `gsettings` commands above.
2. **Wallpaper** — `qtile/config.py` points at
   `~/.local/share/wallpapers/hatsune-miku-1920x1080-22725.jpg`, installed by
   the `wallpapers` package. Replace the file (or edit the path) if you want a
   different one.
3. **Neovim** — the first `nvim` launch bootstraps AstroNvim and downloads its
   plugins; it needs network access and a Nerd Font.
4. **Git identity** — not managed by this repo (to avoid clobbering other
   people's `~/.gitconfig`):
   ```sh
   git config --global user.name  "Your Name"
   git config --global user.email "you@example.com"
   ```
5. **Yazi** — runs with its defaults; add themes/flavours with
   `ya pkg add <owner/repo>`.
6. **Fonts** — the bar uses `JetBrains Mono` and `Font Awesome 7 Free`;
   `ttf-jetbrains-mono(-nerd)` and `otf-font-awesome` come from
   `deps/pacman.txt`.

## Keybindings

`mod` = Super.

| Keys | Action |
| --- | --- |
| `mod + Return` | terminal (kitty) |
| `mod + d` | rofi application launcher |
| `mod + p` | rofi power menu |
| `mod + c` | NetworkManager menu |
| `mod + x` | lock screen (blurred screenshot) |
| `Print` | screenshot to clipboard + `~/Pictures/Screenshots` |
| `mod + F10` | area screenshot to clipboard + `~/Pictures/Screenshots` |
| `mod + space` | keyboard layout toggle (self-healing fallback) |
| `mod + h/j/k/l` | move focus |
| `mod + shift + h/j/k/l` | move window |
| `mod + Tab` | next layout |
| `mod + w` | close window |
| `mod + f` | fullscreen |
| `mod + t` | floating toggle |
| `mod + ctrl + r` | reload Qtile config |
| `mod + ctrl + q` | quit Qtile |
| `mod + 1..5` | switch group (workspace) |
| `mod + shift + 1..5` | move window to group |

## Machine-specific values

Most paths are now portable (`os.path.expanduser`), but two things depend on
hardware:

- **WLAN interface** — `config.py` auto-detects the first wireless NIC under
  `/sys/class/net` and falls back to `wlo1`. The bar's WLAN widget and the
  nm-connection-editor callback use it.
- **Monitor setup / DPI** — Qtile's `Screen` is a single bar; picom uses
  `backend = "glx"`. On NVIDIA or fractional-scaling setups you may need
  `backend = "xrender"` in `picom.conf`.

`scripts/.local/bin/blur-lock` uses the full X root screen size, so it works
across multiple monitors (one lock image covering the combined desktop).

## Notes

- `.backups/` holds pre-stow backups created by `install.sh` and is gitignored.
  Stow itself never deletes your files; `uninstall.sh` only removes symlinks.
- `scripts/.local/bin/blur-lock` captures with `x11grab`, blurs with `ffmpeg`,
  and locks with `i3lock`. `xss-lock` in `qtile/autostart.sh` calls it after
  5 minutes idle and on suspend.
- `scripts/.local/bin/idle-inhibit` is a small `org.freedesktop.ScreenSaver`
  D-Bus daemon; it pauses the idle timer while VLC/browsers hold an inhibitor.
  It needs `python-gobject` (listed in `deps/pacman.txt`).
- `scripts/.local/bin/layout-toggle` is the Qtile fallback bound to
  `Super+Space`: it leaves XKB alone when `grp:win_space_toggle` is active and
  restores the two-layout keymap (starting in Russian) when it was reset.
- `rofi` loads the vendored `lb.rasi`, so the setup does not depend on the
  distro's rofi theme directory.
- GTK is themed two ways: `~/.config/gtk-{3,4}.0/settings.ini` and `gsettings`
  (the `Materia-dark-compact` theme comes from `materia-gtk-theme`).

## Uninstall

```sh
cd ~/dotfiles && ./uninstall.sh
```

This removes the Stow symlinks. Backups in `.backups/` and installed packages
are left alone.

## Wallpaper / artwork

The screenshot in `docs/` and the wallpaper in `wallpapers/` are personal
artwork; replace them before redistributing this repo.

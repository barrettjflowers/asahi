# Repository Guide

## Purpose and environment

- This is the home-directory dotfiles repository for an M2 MacBook Air running Fedora Linux Asahi Remix with Hyprland and KDE/Wayland applications.
- The repository root is the user's home directory. Configuration is tracked in place under `~/.config`; there is no Stow, chezmoi, or deployment layer.
- `.gitignore` ignores everything by default and lists every tracked file by exact path, with no wildcards. A new file, even inside an already-tracked directory, stays ignored until its own `!/path` line is added.
- Read `.github/README.md` before changing desktop configuration. It describes the intended theme, applications, and major config areas.

## Editing conventions

- Preserve the existing visual language and the Apple Silicon/Asahi-specific settings.
- Prefer focused edits to hand-authored configuration. Do not normalize or clean unrelated application-generated files.
- Do not stage the entire repository blindly. Inspect `git status` and stage only intended paths. Most credential and volatile application-state paths under `.config` are intentionally ignored; add a file's line to the root `.gitignore` only when the user explicitly asks to track that file, and only after checking its contents. Never use `git add -f` or wildcard rules to get around it.
- The repo is public. Work-specific aliases go in the untracked `~/.zshrc.local` (sourced by `.zshrc`) and work scripts in `~/.local/bin/work/`; never commit them. Secrets and IDs (`TG_TOKEN`, `TG_CHAT_ID`) come from `~/.zshenv`, which is untracked.
- Many files contain absolute paths under `/home/barrettjflowers`, monitor name `eDP-1`, mount UUIDs, audio device IDs, or remote-host details. Treat these as machine-specific.

## Generated configuration

- `~/.config/colors/colors.sh` is the palette source of truth. Edit its five color values and run it rather than independently changing generated palette outputs.
- The color script generates `colors.css`, `colors.rasi`, `hyprland-colors.conf`, `tmux-colors.conf` (sourced by `~/.tmux.conf`), `~/.config/swaync/style.css`, and `~/.config/swaync/config.json`. It also rewrites the hex in the calendar `today` markup in `~/.config/waybar/config` with `SURFACE` (`BACKGROUND` moved 10% toward white when dark, toward black when light), since Pango markup cannot read `@define-color`.
- The five palette values in `colors.sh` are taken from the kitty theme in `~/.config/kitty/current-theme.conf` (currently Belafonte Day): `BACKGROUND` = `background`, `TEXT` = `foreground`, `INACTIVE` = `selection_background`, `URGENT` = `bell_border_color` (or `color1` when the theme has none, as Belafonte Day does); `ACCENT` is chosen by the user (currently equal to `TEXT`). When the kitty theme changes, update these values, run `colors.sh`, and regenerate the solid wallpaper (`~/Pictures/wallpapers/solid/solid-<BACKGROUND>-6000x4000.png`, referenced from `~/.config/hypr/hyprpaper.conf`).
- `~/.config/waybar/scripts/select.sh` replaces `~/.config/waybar/config` and `style.css` from files under `~/.config/waybar/themes`.
- `~/.config/waybar/config` is an array of two half-width bars, `left` and `right`, that meet at the screen centre so modules hug the hardware notch (2560x1664 at scale 2 = 1280 logical, so each bar has a 640px outer margin; scale 2 because GTK3 apps cannot fractionally scale and render blurry at 1.6). The 93px notch padding lives in `style.css` (`window#waybar.left .modules-right`, `window#waybar.right .modules-left`). Only `left` reserves space; `right` is `"exclusive": false` with `"margin-top": -23`, which equals the left bar's top margin (5) minus its reserved height (28 = `height` 26 + `margin-top` 5 + `margin-bottom` -3); the 5/-3, with the modules' 3px/2px CSS margins, centres the pills between the screen top and the windows' outer border edge for `gaps_out` 9 in `hyprland.lua` (pills span logical y 8–29, the border starts at 37: 8px each side), so a new `gaps_out` needs the margins recomputed. Changing either bar's `height` or margins requires recomputing that value, or the halves stack or misalign. Both bars need `"fixed-center": false`, or the side groups are capped at half the bar width and the window title is truncated. The `left` bar uses `"spacing": 0` with `margin-left` on each module in `style.css` (except `#window`, which has none and squared inner corners so it shares one background with `#workspaces`), and `hyprland/window` adds its `›` prefix via `rewrite`, where a second rule caps the class at 7 chars plus `… ` (jsoncpp sorts rewrite keys and every matching rule applies in turn, so the cap key must sort before the prefix rule `^(.+)$` and must not add the prefix itself), so with no focused window the module is empty and takes no gap; GTK3 ignores negative margins, so bar spacing cannot be cancelled in CSS; the `right` bar instead wraps `cpu`, `custom/memory` and `custom/weather` in `group/metrics` (no spacing inside a group), and the background sits on `#metrics`. `network` has no `rewrite`, so its SSID uses a 10-char cap via `"max-length": 13` (icon + space + 10 + `…`; GTK ellipsizes by width; the Propo font keeps text monospace but icons are wider than one cell, so the cap can cut a character or two early). GTK cannot put a space after its `…`, so `#network` instead always has one extra character (8px at 13px JetBrainsMono) of right padding in `style.css`.
- SwayNC files and selected Waybar files are rendered outputs; change their producer when the desired change should survive regeneration.

## System snapshots

- `~/.config/asahi` stores host snapshots refreshed by the user's crontab every 15 minutes.
- `crontab` mirrors `crontab -l`; `grub` mirrors `/etc/default/grub`; `fstab` mirrors `/etc/fstab`.
- `cajita_crontab` mirrors `crontab -l` of the `debian` user on the remote host `cajita` (pulled over SSH with `BatchMode`; written via a `.tmp` file so a failed connection keeps the previous copy). Cajita's root crontab is empty and its `/etc/crontab`/`cron.d` are stock Debian, so they are not mirrored.
- `packages` is a sorted inventory of installed RPM package names, versions, releases, and architectures.
- Snapshot files describe current state; they are not restoration scripts and should not be edited directly.
- The crontab also runs `~/.scripts/security-scan.sh` daily at 07:30 (script untracked). It collects facts about this public repo (secret patterns in tree and history, values masked) and cajita (over SSH with `sudo -n`, plus an `nmap -p-` of its public IP via hairpin NAT), has `claude -p --tools ""` write the report, and sends it with `ntfy.sh`. Reports and facts go to `~/.local/state/security-scan/` (30 days).
- To change snapshot jobs, edit `~/.config/asahi/crontab` and immediately install it with `crontab ~/.config/asahi/crontab`; otherwise the next snapshot may overwrite the edit.

## Systemd configuration

- User units and enablement links are under `~/.config/systemd/user`. None are tracked: the directory stays local and untracked unless the user asks to track a file.
- Enablement symlinks under `*target.wants` may target local units, `/usr/lib/systemd/user`, or `/dev/null`; preserve symlinks when editing or copying.
- Sunshine is the only remote desktop service; WayVNC and noVNC were removed. Remote desktop units can expose network services. Do not change bind addresses, startup behavior, or enablement without explicit approval.
- Lan Mouse (keyboard/mouse to the iMac) is started from `hyprland.lua`, not systemd, with emulation set to `dummy` so nothing can control this laptop. `~/.local/bin/lan-mouse` is v0.11.0 (the newer `main` builds cannot talk to a 0.11.0 peer) built with `~/.local/share/lan-mouse/pointer-speed-v0.11.0.patch` and `cargo build --release --locked --no-default-features --features layer_shell_capture`; the patch adds the `LAN_MOUSE_*` variables. Binary, patch and `~/.config/lan-mouse` are untracked.
- After user-unit changes, verify with `systemd-analyze --user verify <unit>` where applicable, then run `systemctl --user daemon-reload` only when applying the change is intended.

## Boot chain

- Chain: m1n1 stage 1 → m1n1 stage 2 → custom quiet U-Boot → GRUB → Linux. `update-m1n1` (run by the kernel-install hook `15-update-m1n1.install` and by m1n1 package updates) builds `/boot/efi/m1n1/boot.bin` from `/usr/lib64/m1n1/m1n1.bin`, the kernel's DTBs and the U-Boot named in `/etc/sysconfig/update-m1n1` (`U_BOOT=/usr/local/share/uboot/apple_m1/u-boot-nodtb.bin`). Both that file and `/etc/default/grub` are `%config(noreplace)`, so package updates keep them.
- The U-Boot is built from the Asahi fork in `~/.local/src/u-boot` (`AsahiLinux/u-boot`, branch `asahi`, commit `b33034a`, 2026.07; built 2026-12-13 when Fedora's `uboot-images-armv8` was `2026.07-101.fc44`). Changes from stock: `board/apple/mac/mac.env` sets `stdout=serial` and `stderr=serial` (nothing on screen); `.config` disables `VIDEO_LOGO` and `DISPLAY_BOARDINFO_LATE` and sets `BOOTDELAY=0`. `TOOLS_LIBCRYPTO`, `TOOLS_FIT_SIGNATURE` and `TOOLS_KWBIMAGE` are disabled only because Fedora's `openssl-devel` lacks `openssl/engine.h`. The previous custom build is kept as `u-boot-nodtb.bin.noisy`.
- The tty1 login console uses `FONT=JetBrainsMonoNFM-SemiBold-32` in `/etc/vconsole.conf`: a 16x32 PSF built from the JetBrainsMono NFM SemiBold TTF by `~/.scripts/ttf2psf.py` (untracked), reusing `latarcyrheb-sun32`'s glyph slots, unicode table and box-drawing glyphs. Built copy in `~/.local/share/consolefonts/`, installed to `/usr/lib/kbd/consolefonts/`; dracut copies it into the initramfs, so after rebuilding it run `sudo dracut -f`.
- Because U-Boot prints nothing on screen, GRUB uses `GRUB_TERMINAL_OUTPUT="gfxterm"` so its menu stays visible.
- **On every system update (dnf upgrade, system-upgrade, or when the user asks about updating), check:**
  1. `rpm -q uboot-images-armv8`. If newer than `2026.07-101.fc44`, Asahi changed U-Boot; tell the user and offer a rebuild: `git -C ~/.local/src/u-boot pull`, reapply the `mac.env` edit, `make apple_m1_defconfig`, reapply the config changes above with `scripts/config`, `make olddefconfig && make -j$(nproc)`, then (user, sudo) `install -m644 ~/.local/src/u-boot/u-boot-nodtb.bin /usr/local/share/uboot/apple_m1/u-boot-nodtb.bin && update-m1n1`. Then update the commit and version recorded here.
  2. `ls /etc/sysconfig/update-m1n1.rpmnew /etc/default/grub.rpmnew` for new upstream defaults to merge by hand.
  3. If a kernel was updated, warn that the first reboot is where a pinned U-Boot could fail to read newer DTBs. Recovery: macOS, mount the ESP, copy `m1n1/boot.bin.old` (previous kernel's DTBs) over `m1n1/boot.bin`.

## Hardware video decode (AVD)

- The Apple Video Decoder (`apple_avd`, `/dev/video2`) decodes H.264, HEVC and VP9. Fedora's `avd-fw` package (copr `@asahi/kernel`, 0.2) is built with `-Dvideo-codecs=all_free`, which leaves out H.264 and HEVC (the firmware's config block at the end of the file reads `AVDc` + codec bits; `0x0c` = VP9 + AV1, `0x0f` = all).
- `/usr/lib/firmware/updates/apple/avd-fw-*.bin` (found before the packaged files) are built from `~/.local/src/avd-fw`: the v0.2 tarball with Fedora's three patches (`git apply`; `patch` is not installed), `meson setup build --cross-file arm-none-eabi-gcc.ini -Dvideo-codecs=all`. Built 2026-12-13. Without a reboot, the driver reloads firmware via `unbind`/`bind` of `269070000.video-codec` in `/sys/bus/platform/drivers/avd/`.
- VA-API: `/usr/lib64/dri/asahi_drv_video.so` from `~/.local/src/asahi-va-driver` (`AsahiLinux/asahi-va-driver`, commit `60e1558`, 2026-11-14), installed with `meson install`; not packaged. Needs `libva-devel`. libva picks it without `LIBVA_DRIVER_NAME` (the GPU's DRM driver is named `asahi`). Check with `vainfo --display drm`. mpv: `--hwdec=vaapi` (or `vaapi-copy` with `--vo=null`); ffmpeg: `-hwaccel vaapi`. Output is bit-identical to software decode; ~6x realtime at 2560x1664@60 using ~20 % of one core.
- Vivaldi uses it (`VaapiVideoDecoder` in `vivaldi://media-internals`; profiles under "Video Acceleration Information" in `vivaldi://gpu`). M2's AVD has no AV1, and YouTube prefers AV1, so the enhanced-h264ify extension blocks AV1 only (VP9 stays allowed).
- Both build dirs were moved from a temp dir: rebuild with `meson setup --wipe build` first.
- **On updates:** if `avd-fw` or the kernel's `apple_avd` changes, the override in `firmware/updates` may be too old for the new driver (`dmesg | grep avd`); rebuild from the new `avd-fw` source RPM (`dnf download --source avd-fw`) with `-Dvideo-codecs=all`. To go back to the package: delete the files in `firmware/updates/apple/`.

## Sensitive and application-owned state

- Never print, summarize, or casually modify credential material under `~/.config/rclone`, `~/.config/sunshine/credentials`, `~/.config/pulse/cookie`, Go telemetry tokens, OBS service settings, or OBS WebSocket settings.
- Treat browser profiles, crash reports, recent-file histories, Aseprite sessions/logs, Audacity registries, `~/.config/dconf/user`, Go telemetry state, OBS logs/profiler data, and Neovim's pack lock as application-owned unless the task explicitly targets them.
- `~/.config/vivaldi-snapshot` is ignored local state and should remain untracked.

## Claude Code mods

- `~/.claude/mods/<name>` holds personal Claude Code mods (hooks modules). Every session loads them through `CLAUDE_CODE_PLUGIN_DIRS` (colon-separated) in the `env` block of the untracked `~/.claude/settings.json`; a new mod needs its folder added there. `~/.claude/mods` is not tracked in this repo; `quiet-footer` has its own repo (`github.com/barrettjflowers/quiet-footer`). Each mod's `.claude-plugin/types/` is written by Claude Code on load and stays untracked.
- `speak` reads replies aloud through `~/.config/hypr/scripts/voice-agent.sh` (`/speak` toggles it) and puts its label at the end of the hint line under the prompt. `quiet-footer` drops `-- INSERT --`, the mode-cycle key hint and the `← N agent` hint from that line; the permission-mode label and the ` · ` after it cannot be hidden, since Claude Code redraws them in front of any rewritten line (an idle footer reads `auto mode on · main`: the mod shows the git branch first, read on `session.start` and after every turn). It also declines Claude Code's hint and upsell toasts (`ui.offer`), which keeps the notification row above the prompt empty; warnings (e.g. tmux `focus-events` off) still show there. Scroll speed is `CLAUDE_CODE_SCROLL_SPEED` (5) in the same `env` block. Check a mod with `claude plugin validate <folder>` and `claude plugin test <folder>`.

# m1n1 direct boot (no U-Boot, no GRUB)

> **Status: reverted 2026-12-13.** About 1 s faster, not worth losing the boot menu.
> The Mac is back on m1n1 → quiet custom U-Boot → GRUB (see the Boot chain section in
> `AGENTS.md`). The script and notes below are kept for reference.

Log of the boot-chain change made 2026-12-13 on this M2 MacBook Air (`apple,j413`, t8112),
Fedora Asahi Remix 44, kernel `7.3.4-401.asahi.fc44.aarch64+16k`.

## Chain

| | Chain |
|---|---|
| Before | m1n1 stage 1 → m1n1 stage 2 → U-Boot → GRUB → Linux |
| After | m1n1 stage 1 → m1n1 stage 2 (kernel + initramfs inside) → Linux |

Stage 1 (installed by the Asahi installer into the Apple boot policy) is unchanged. It
chainloads `m1n1/boot.bin` from the ESP (`/boot/efi`, `nvme0n1p5`). Only that file changed.

## How boot.bin is built

`~/.scripts/m1n1-direct.py` concatenates, in the order the m1n1 user guide gives:

1. `/usr/lib64/m1n1/m1n1.bin`
2. Variables: `chosen.m1n1-direct=1` (marker), `chosen.bootargs=<args>`, plus any
   `chosen.*`, `display=`, `mitigations=` lines from `/etc/m1n1.conf`
3. DTBs: `t6*.dtb` and `t81*.dtb` for the kernel version (same set as `update-m1n1`)
4. Initramfs, gzip
5. Kernel `Image`, gzip

Fedora-specific conversions (m1n1 only reads gzip/xz):

- `vmlinuz` is an EFI zboot PE (`MZ...zimg`) with a zstd payload. The script reads the
  payload offset/size from the header, unpacks it, checks the arm64 `ARM\x64` magic at
  0x38 and recompresses with gzip.
- The dracut initramfs is zstd. The script unpacks it, checks for a newc cpio and
  recompresses with gzip.

Boot args come from `/etc/kernel/cmdline` (GRUB's `BOOT_IMAGE=` and duplicates dropped).
GRUB's `/etc/default/grub` is no longer read at boot. Change args in `/etc/kernel/cmdline`,
then rebuild.

Result: `boot.bin` is about 90 MB (was 9.9 MB with U-Boot).

## Commands

```sh
# rebuild for the running kernel and install (keeps boot.bin.old, and boot.bin.uboot once)
sudo python3 -I ~/.scripts/m1n1-direct.py --out /boot/efi/m1n1/boot.bin --install

# build for another kernel
sudo python3 -I ~/.scripts/m1n1-direct.py --kver <version> --out /boot/efi/m1n1/boot.bin --install

# check the running system booted this way
test -e /proc/device-tree/chosen/m1n1-direct && echo direct
```

## Files on the ESP

| File | What |
|---|---|
| `/boot/efi/m1n1/boot.bin` | Live, direct-boot image |
| `/boot/efi/m1n1/boot.bin.uboot` | Original U-Boot image, written once, never overwritten |
| `/boot/efi/m1n1/boot.bin.old` | Previous `boot.bin`, rotated on each install |

## Undo (from Fedora)

```sh
sudo update-m1n1     # rebuilds the stock m1n1 + DTBs + U-Boot boot.bin
```

## Recovery (Fedora will not boot)

1. Hold power 10 s to force off.
2. Hold power until the boot picker shows, pick macOS.
3. `diskutil list`, find the vfat `EFI - FEDOR` partition (likely `disk0s5`).
4. `diskutil mount disk0s5`
5. `cp "/Volumes/EFI - FEDOR/m1n1/boot.bin.uboot" "/Volumes/EFI - FEDOR/m1n1/boot.bin"`
6. Reboot, pick Fedora. Back on U-Boot + GRUB.

## Known gaps

- **Kernel updates:** the stock `/usr/lib/kernel/install.d/15-update-m1n1.install` still
  runs on every kernel install and rewrites `boot.bin` with U-Boot. That is safe (boot falls
  back to GRUB) but undoes direct boot until the script is rerun. Overriding it with
  `/etc/kernel/install.d/15-update-m1n1.install` is not done yet.
- No boot menu: one kernel per `boot.bin`. Older kernel = rerun with `--kver`.
- No UEFI: `efibootmgr`, systemd-boot, UKIs do not apply while this is active.
- Untested and unsupported by Fedora Asahi.

## Timing

| Setup | Power-on to login |
|---|---|
| U-Boot + GRUB (7.3.4) | ~25 s |
| Direct (7.3.4) | ~24 s (about 1 s faster) |

#!/usr/bin/python3 -I
"""Build an m1n1 stage-2 boot.bin that boots Linux directly (no U-Boot/GRUB).

Layout (per the m1n1 user guide): m1n1.bin, var lines, DTBs, initramfs.gz, Image.gz
Fedora ships the kernel as an EFI zboot (zstd) and the initramfs as zstd; m1n1 only
reads gzip/xz, so both are unpacked and recompressed with gzip.

Usage:
  m1n1-direct.py [--kver VER] [--initramfs PATH] --out PATH [--install]

--install: OUT is the live boot.bin. Writes OUT.new, keeps a one-time
           OUT.uboot copy of the first non-direct boot.bin, rotates OUT -> OUT.old,
           then renames OUT.new -> OUT.
Undo: cp OUT.uboot OUT   (or: sudo update-m1n1)
"""
import argparse, glob, gzip, os, platform, shutil, struct, sys
from compression import zstd

M1N1 = "/usr/lib64/m1n1/m1n1.bin"
CMDLINE = "/etc/kernel/cmdline"
M1N1_CONF = "/etc/m1n1.conf"
MARK = b"chosen.m1n1-direct=1\n"


def die(msg):
    sys.exit(f"m1n1-direct: ERROR: {msg}")


def raw_kernel(path):
    data = open(path, "rb").read()
    if data[:2] == b"MZ" and data[4:8] == b"zimg":  # EFI zboot wrapper
        off, size = struct.unpack_from("<II", data, 8)
        comp = data[24:32].rstrip(b"\0")
        payload = data[off:off + size]
        if comp == b"zstd":
            img = zstd.ZstdDecompressor().decompress(payload)  # trailing size bytes ignored
        elif comp == b"gzip":
            img = gzip.decompress(payload)
        else:
            die(f"unsupported zboot compression {comp!r}")
    else:
        img = data
    if img[0x38:0x3C] != b"ARM\x64":
        die(f"{path}: no arm64 Image magic after unpacking")
    return img


def initramfs_cpio(path):
    data = open(path, "rb").read()
    if data[:4] == b"\x28\xb5\x2f\xfd":
        out = zstd.decompress(data)  # handles multiple frames
    elif data[:2] == b"\x1f\x8b":
        out = gzip.decompress(data)
    elif data[:6] in (b"070701", b"070702"):
        die(f"{path}: starts with an uncompressed early cpio; not handled")
    else:
        die(f"{path}: unknown initramfs compression")
    if out[:6] not in (b"070701", b"070702"):
        die(f"{path}: decompressed data is not a newc cpio archive")
    return out


def bootargs():
    seen, args = set(), []
    for a in open(CMDLINE).read().split():
        if a.startswith("BOOT_IMAGE=") or a in seen:
            continue
        seen.add(a)
        args.append(a)
    if not any(a.startswith("root=") for a in args):
        die(f"{CMDLINE}: no root= argument")
    return " ".join(args)


def conf_lines():
    lines = []
    if os.path.exists(M1N1_CONF):
        for line in open(M1N1_CONF):
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith("chosen.bootargs="):
                die(f"{M1N1_CONF}: set boot args in {CMDLINE}, not here")
            if line.startswith(("chosen.", "display=", "mitigations=")):
                lines.append(line)
    return lines


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--kver", default=platform.release())
    p.add_argument("--initramfs")
    p.add_argument("--out", required=True)
    p.add_argument("--install", action="store_true")
    a = p.parse_args()

    kernel = f"/usr/lib/modules/{a.kver}/vmlinuz"
    if not os.path.exists(kernel):
        kernel = f"/boot/vmlinuz-{a.kver}"
    initrd = a.initramfs or f"/boot/initramfs-{a.kver}.img"
    dtbs = []
    for base in (f"/usr/lib/modules/{a.kver}/dtb/apple", f"/boot/dtb-{a.kver}/apple"):
        dtbs = sorted(glob.glob(f"{base}/t6*.dtb") + glob.glob(f"{base}/t81*.dtb"))
        if dtbs:
            break
    if not dtbs:
        die(f"no DTBs found for {a.kver}")
    if not os.path.isdir(f"/usr/lib/modules/{a.kver}/kernel"):
        die(f"modules for {a.kver} are not installed")

    img = raw_kernel(kernel)
    cpio = initramfs_cpio(initrd)
    args = bootargs()
    vars_ = [f"chosen.bootargs={args}"] + conf_lines()

    blob = bytearray(open(M1N1, "rb").read())
    blob += MARK
    blob += ("\n".join(vars_) + "\n").encode()
    for d in dtbs:
        blob += open(d, "rb").read()
    blob += gzip.compress(cpio, 6)
    blob += gzip.compress(img, 9)

    new = a.out + ".new"
    with open(new, "wb") as f:
        f.write(blob)
        f.flush()
        os.fsync(f.fileno())

    if a.install and os.path.exists(a.out):
        cur = open(a.out, "rb").read()
        uboot = a.out + ".uboot"
        if MARK not in cur and not os.path.exists(uboot):
            shutil.copy2(a.out, uboot)  # permanent U-Boot fallback, never overwritten
        if cur != bytes(blob):
            shutil.copy2(a.out, a.out + ".old")
    os.replace(new, a.out)
    os.sync()

    print(f"m1n1-direct: wrote {a.out} ({len(blob)/1e6:.1f} MB)")
    print(f"  kernel    {kernel} -> raw {len(img)/1e6:.1f} MB")
    print(f"  initramfs {initrd} -> cpio {len(cpio)/1e6:.1f} MB")
    print(f"  dtbs      {len(dtbs)}")
    print(f"  bootargs  {args}")
    for v in vars_[1:]:
        print(f"  option    {v}")
    if a.install:
        for f in (a.out, a.out + ".uboot", a.out + ".old"):
            if os.path.exists(f):
                print(f"  on ESP    {f} ({os.path.getsize(f)/1e6:.1f} MB)")


if __name__ == "__main__":
    main()

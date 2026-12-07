#!/usr/bin/env python3
"""Extract .ko files from Android vendor_boot v4 ramdisk fragments.

Uses the host lz4 executable for LZ4 streams; never executes archive contents.
Only regular .ko files with safe relative names are extracted from newc cpio.
"""
import argparse
import gzip
from pathlib import Path, PurePosixPath
import struct
import subprocess


def align(value, page):
    return (value + page - 1) // page * page


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("image", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    raw = args.image.read_bytes()
    if raw[:8] != b"VNDRBOOT" or struct.unpack_from("<I", raw, 8)[0] != 4:
        raise SystemExit("expected vendor_boot header v4")
    page = struct.unpack_from("<I", raw, 12)[0]
    if page not in (2048, 4096, 8192, 16384):
        raise SystemExit("invalid page size")
    ramdisk_size = struct.unpack_from("<I", raw, 24)[0]
    header_size, dtb_size = struct.unpack_from("<II", raw, 2096)
    table_size, count, entry_size = struct.unpack_from("<III", raw, 2112)
    start = align(header_size, page)
    table = start + align(ramdisk_size, page) + align(dtb_size, page)
    if entry_size < 108 or count * entry_size > table_size or table + table_size > len(raw):
        raise SystemExit("invalid ramdisk table")
    extracted = 0
    for index in range(count):
        size, offset = struct.unpack_from("<II", raw, table + index * entry_size)
        if offset + size > ramdisk_size:
            raise SystemExit("ramdisk fragment outside declared range")
        data = raw[start + offset:start + offset + size]
        if not data:
            continue
        if data[:2] == b"\x1f\x8b":
            data = gzip.decompress(data)
        elif data[:6] not in (b"070701", b"070702"):
            data = subprocess.run(["lz4", "-dc"], input=data, stdout=subprocess.PIPE,
                                  check=True).stdout
        pos = 0
        while pos + 110 <= len(data):
            if data[pos:pos + 6] not in (b"070701", b"070702"):
                raise SystemExit(f"invalid cpio header in fragment {index} at {pos}")
            mode = int(data[pos + 14:pos + 22], 16)
            size = int(data[pos + 54:pos + 62], 16)
            namesize = int(data[pos + 94:pos + 102], 16)
            name_end = pos + 110 + namesize
            if not namesize or name_end > len(data):
                raise SystemExit("truncated cpio filename")
            name = data[pos + 110:name_end - 1].decode()
            content = align(name_end, 4)
            if content + size > len(data):
                raise SystemExit("truncated cpio content")
            if name == "TRAILER!!!":
                break
            path = PurePosixPath(name)
            if path.is_absolute() or ".." in path.parts:
                raise SystemExit(f"unsafe archive path: {name}")
            if name.endswith(".ko") and mode & 0o170000 == 0o100000:
                target = args.output / f"fragment-{index}" / path
                target.parent.mkdir(parents=True, exist_ok=True)
                if target.exists():
                    raise SystemExit(f"refusing to overwrite {target}")
                target.write_bytes(data[content:content + size])
                extracted += 1
            pos = align(content + size, 4)
    if not extracted:
        raise SystemExit("no kernel modules found")
    print(f"extracted {extracted} vendor_boot modules from {count} fragments")


if __name__ == "__main__":
    main()

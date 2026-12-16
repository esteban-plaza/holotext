#!/usr/bin/env python3
"""Build a Windows .ico from an SVG icon (macOS: uses qlmanage and sips).

    python3 -I scripts/make_ico.py data/icons/holotext.svg packaging/windows/holotext.ico

The SVG is rendered once at 1024 px, downscaled to each size with sips, and the
PNGs are packed into a Vista-style ICO (PNG-compressed entries), using only the
standard library.
"""

import os
import struct
import subprocess
import sys
import tempfile

SIZES = (16, 24, 32, 48, 64, 128, 256)


def run(args):
    subprocess.run(args, check=True)


def render_png_files(svg_path, workdir):
    """Return {size: png_bytes} for every size in SIZES."""
    run(["qlmanage", "-t", "-s", "1024", "-o", workdir, svg_path])
    master = os.path.join(workdir, os.path.basename(svg_path) + ".png")

    images = {}
    for size in SIZES:
        dst = os.path.join(workdir, f"icon-{size}.png")
        run(["sips", "-z", str(size), str(size), master, "--out", dst])
        with open(dst, "rb") as f:
            images[size] = f.read()
    return images


def build_ico(images):
    """Pack {size: png_bytes} into an ICO file body."""
    count = len(images)
    header = struct.pack("<HHH", 0, 1, count)

    entries = []
    blobs = []
    offset = 6 + 16 * count
    for size in sorted(images):
        data = images[size]
        wh = 0 if size >= 256 else size  # a 0 width/height byte means 256
        entries.append(
            struct.pack("<BBBBHHII", wh, wh, 0, 0, 1, 32, len(data), offset)
        )
        blobs.append(data)
        offset += len(data)

    return header + b"".join(entries) + b"".join(blobs)


def main(argv):
    if len(argv) != 3:
        sys.stderr.write("usage: make_ico.py <in.svg> <out.ico>\n")
        return 2
    svg_path, out_path = os.path.abspath(argv[1]), os.path.abspath(argv[2])

    with tempfile.TemporaryDirectory() as workdir:
        images = render_png_files(svg_path, workdir)

    with open(out_path, "wb") as f:
        f.write(build_ico(images))
    print(out_path)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

#!/usr/bin/env python3
"""Force every screenshot to exactly what App Store Connect accepts.

Generated images almost never come out at 1290 x 2796 — most tools emit their
own aspect ratio. A plain resize to the target would stretch the artwork, so
this scales to the correct WIDTH, keeping proportions, and then fixes the height
at the bottom edge: cropping there when the image is too tall, extending the
background colour when it is too short.

The bottom is the safe end. Every one of these layouts puts the headline at the
top and lets the phone bleed off the bottom, so losing or gaining a strip down
there is invisible. Doing it at the top would clip the headline.

Also flattens away any alpha channel, which is an automatic rejection.

Writes every size App Store Connect might ask for, from the same sources. Which
slots a listing shows depends on the app record: a 6.9" slot wants 1290 x 2796
while a 6.5" slot rejects that and wants 1284 x 2778. The two ratios are within
a fraction of a percent of each other, so one source image serves both.

    python3 store/fix_screenshots.py            # all iPhone sizes
    python3 store/fix_screenshots.py --ipad     # iPad as well
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
INBOX = ROOT / "store" / "inbox"

# name -> (width, height)
IPHONE_SIZES = {
    "iphone-6.5": (1284, 2778),  # 6.5" slot: iPhone 11 Pro Max, XS Max, and the
                                 # slot many existing app records still show
    "iphone-6.9": (1290, 2796),  # 6.9" slot: current Pro Max sizes
}
IPAD_SIZES = {
    "ipad-13": (2064, 2752),
}


def bottom_colour(im: Image.Image) -> tuple[int, int, int]:
    """Average of the bottom row, so any padding blends into the gradient."""
    row = im.crop((0, im.height - 1, im.width, im.height)).resize((1, 1))
    return row.getpixel((0, 0))[:3]


def fix(src: Path, dst: Path, target: tuple[int, int]) -> str:
    tw, th = target
    im = Image.open(src)
    had_alpha = im.mode in ("RGBA", "LA", "P")

    # Flatten onto the image's own bottom colour rather than white, so a
    # transparent corner does not turn into a bright square.
    if had_alpha:
        im = im.convert("RGBA")
        bg = Image.new("RGB", im.size, bottom_colour(im.convert("RGB")))
        bg.paste(im, mask=im.split()[-1])
        im = bg
    else:
        im = im.convert("RGB")

    ow, oh = im.size
    if (ow, oh) == target:
        im.save(dst, "PNG")
        return f"already correct{', flattened alpha' if had_alpha else ''}"

    # Scale on width, never distorting.
    scaled_h = round(oh * tw / ow)
    im = im.resize((tw, scaled_h), Image.LANCZOS)

    if scaled_h > th:
        im = im.crop((0, 0, tw, th))
        note = f"{ow}x{oh} -> scaled, cropped {scaled_h - th}px off the bottom"
    elif scaled_h < th:
        canvas = Image.new("RGB", target, bottom_colour(im))
        canvas.paste(im, (0, 0))
        im = canvas
        note = f"{ow}x{oh} -> scaled, extended {th - scaled_h}px at the bottom"
    else:
        note = f"{ow}x{oh} -> scaled"

    im.save(dst, "PNG")
    return note + (", flattened alpha" if had_alpha else "")


def main() -> int:
    targets = dict(IPHONE_SIZES)
    if "--ipad" in sys.argv:
        targets.update(IPAD_SIZES)

    files = sorted(
        p for p in INBOX.iterdir()
        if p.is_file() and p.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"}
    )
    if not files:
        print(f"Nothing in {INBOX.relative_to(ROOT)} — drop the images there first.")
        return 1

    total = 0
    for name, target in targets.items():
        outdir = ROOT / "store" / "screenshots" / name
        outdir.mkdir(parents=True, exist_ok=True)
        print(f"\n{name}  ({target[0]} x {target[1]})")
        for src in files:
            dst = outdir / (src.stem + ".png")
            try:
                note = fix(src, dst, target)
                print(f"  {src.name:<28} {note}")
                total += 1
            except Exception as exc:  # noqa: BLE001
                print(f"  {src.name:<28} FAILED: {exc}")
                return 1

    print(f"\n{total} image(s) written across {len(targets)} size(s). "
          f"Now run ./store/verify.sh")
    return 0


if __name__ == "__main__":
    sys.exit(main())

"""Check and fix the category photos in assets/images/.

Each category tile loads assets/images/<slug>.jpeg (see lib/widget/category_data.dart).
Photos saved from the web are often AVIF/WebP/PNG even when named .jpeg, and
Flutter can't reliably show AVIF on phones. This script:
  - lists which category photos are present or missing
  - converts any present photo that isn't a real JPEG into one
    (the original is kept in tool/photo_backups/, outside the app bundle)
  - with --resize, shrinks large photos to 600px wide to keep the app small

Usage (needs Pillow: pip install pillow):
  python tool/category_photos.py
  python tool/category_photos.py --resize
"""
import os
import re
import shutil
import sys

from PIL import Image

CATEGORIES = [
    "Dresses", "Skirts", "Shorts", "Tops", "T-shirts", "Shirts", "Jeans",
    "Trousers", "Co-ord Sets", "Jumpsuits", "Rompers", "Sarees", "Suits",
    "Salwar", "Anarkali Dresses", "Kurtis", "Lehengas", "Indo-Western Wear",
    "Dupattas", "Winter Wear", "Nightwear",
]
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "assets", "images")
BACKUPS = os.path.join(HERE, "photo_backups")


def slug(name):
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def main():
    resize = "--resize" in sys.argv
    missing = []
    for name in CATEGORIES:
        path = os.path.join(ROOT, slug(name) + ".jpeg")
        if not os.path.exists(path):
            missing.append(f"{slug(name)}.jpeg  ({name})")
            continue
        with Image.open(path) as im:
            fmt = im.format
            needs_resize = resize and im.width > 600
            if fmt == "JPEG" and not needs_resize:
                print(f"ok        {slug(name)}.jpeg")
                continue
            rgb = im.convert("RGB")
        if needs_resize:
            rgb = rgb.resize((600, round(rgb.height * 600 / rgb.width)), Image.LANCZOS)
        if fmt != "JPEG":
            os.makedirs(BACKUPS, exist_ok=True)
            shutil.copy(path, os.path.join(BACKUPS, f"{slug(name)}.{fmt.lower()}"))
        rgb.save(path, "JPEG", quality=88)
        print(f"fixed     {slug(name)}.jpeg  (was {fmt}{', resized' if needs_resize else ''})")
    if missing:
        print("\nMissing photos (tile shows an icon until added):")
        for m in missing:
            print("  assets/images/" + m)


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Patch build/web/assets/FontManifest.json after `flutter build web`.

Why this exists — اقرأ قبل ما تحذفو:
  Flutter 3.50 غيّر codepoints تاع أيقونات MaterialIcons (مثلاً add صار
  U+E047 بدل U+E145). ملف MaterialIcons-Regular.ttf القديم (v1.017) اللي
  يتباع في CDN (Google Fonts / jsDelivr / npm) ما فيهش هاد codepoints
  الجديدة: 6 أيقونات من التطبيق ما كاينينش فيه أصلاً (tune, arrow_back,
  arrow_forward, bookmark_border, public, star) و 3 آخرين يبانو بأيقونات
  غلط (add يبان مربع أبيض). النتيجة: أيقونات فارغة (tofu) في نسخة الويب.

  الحل: نضمّن الخط المقصوص (tree-shaken) اللي ولّدو Flutter نفسه أثناء
  البناء — فيه بالضبط الأيقونات المستعملة بالـ codepoints الصحيحة — داخل
  FontManifest.json كـ data: URI. هكا ما نحتاجوش أي ملف خط خارجي،
  والخط يتحمّل مع التطبيق من نفس المكان.

  الخط المقصوص صغير (حوالي 2.6KB)، فالـ base64 ديالو حوالي 3.5KB.

Usage (من جذر المشروع، بعد كل `flutter build web`):
    python3 tools/patch_web_fonts.py

The script verifies with fontTools (if available) that each embedded font
parses and contains the icon codepoints the app uses, then rewrites
build/web/assets/FontManifest.json.
"""

import base64
import json
import sys
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent.parent
BUILD_WEB = PROJECT_ROOT / "build" / "web"
FONTS_DIR = BUILD_WEB / "assets" / "fonts"
MANIFEST = BUILD_WEB / "assets" / "FontManifest.json"

# codepoints تاع كل الأيقونات المستعملة في lib/ (من Flutter 3.50 Icons).
REQUIRED_CODEPOINTS = {
    "add": 0xE047,
    "tune": 0xE683,
    "arrow_back": 0xE092,
    "arrow_forward": 0xE09B,
    "more_vert": 0xE404,
    "bookmark_border": 0xE0F4,
    "history": 0xE314,
    "public": 0xE4F0,
    "home": 0xE318,
    "refresh": 0xE514,
    "search": 0xE567,
    "star": 0xE5F9,
    "star_border": 0xE5FA,
    "close": 0xE16A,
    "check": 0xE156,
    "edit_outlined": 0xF00D,
    "delete_outline": 0xE1BB,
}

# (font family في FontManifest, اسم الملف, نوع MIME)
FONTS = [
    ("MaterialIcons", "MaterialIcons-Regular.otf", "font/otf"),
    ("packages/cupertino_icons/CupertinoIcons", "CupertinoIcons.ttf",
     "font/ttf"),
]


def check_font(path: Path, label: str) -> None:
    """Verify the font file parses and (for MaterialIcons) has the icons."""
    try:
        from fontTools.ttLib import TTFont
    except ImportError:
        print(f"  [تحذير] fontTools ما كاينش — نتخطى فحص {label}")
        return
    font = TTFont(str(path))
    cmap = font.getBestCmap()
    if label == "MaterialIcons":
        missing = [n for n, cp in REQUIRED_CODEPOINTS.items()
                   if cp not in cmap]
        if missing:
            raise SystemExit(
                f"خطأ: الخط {path} ناقصو الأيقونات: {', '.join(missing)}")
    print(f"  {label}: {len(cmap)} glyphs، الفحص تمام")


def main() -> int:
    if not MANIFEST.exists():
        print(f"خطأ: {MANIFEST} ما كاينش — بني الويب أولاً "
              "(flutter build web)")
        return 1

    entries = []
    for family, filename, mime in FONTS:
        path = FONTS_DIR / filename
        if not path.exists():
            print(f"  نتخطى {family}: {path} ما كاينش "
                  "(ما كاين حتى أيقونة تستعملو)")
            continue
        check_font(path, family)
        data = base64.b64encode(path.read_bytes()).decode("ascii")
        entries.append({
            "family": family,
            "fonts": [{"asset": f"data:{mime};base64,{data}"}],
        })
        print(f"  {family}: {path.stat().st_size} bytes -> "
              f"data URI ({len(data)} chars)")

    if not any(e["family"] == "MaterialIcons" for e in entries):
        print("خطأ: خط MaterialIcons ما تلقاش — ما نقدرش نصلح الأيقونات")
        return 1

    MANIFEST.write_text(json.dumps(entries), encoding="utf-8")
    print(f"تكتب {MANIFEST} ({len(entries)} خطوط مضمّنة)")
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Apply NovaReal's complete landscape-first Android branding to Amethyst."""
from pathlib import Path
import re

ROOT = Path("upstream/Amethyst-Android/app_pojavlauncher/src/main")
LAYOUT_TEMPLATE = Path("branding/novareal_landscape_launcher.xml")

# Both resource variants use the same carefully arranged landscape dashboard.
layout_text = LAYOUT_TEMPLATE.read_text(encoding="utf-8")
for relative in ("res/layout/fragment_launcher.xml", "res/layout-land/fragment_launcher.xml"):
    target = ROOT / relative
    if not target.parent.exists():
        target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(layout_text, encoding="utf-8")

# Set both the app label and the launcher's short label.
strings = ROOT / "res/values/strings.xml"
stx = strings.read_text(encoding="utf-8")
for key in ("app_name", "app_short_name"):
    pattern = rf'(<string\s+name="{key}"[^>]*>).*?(</string>)'
    stx, count = re.subn(pattern, rf'\g<1>NovaReal Launcher\g<2>', stx, count=1)
    if count != 1:
        raise SystemExit(f"Could not set Android resource {key}")
strings.write_text(stx, encoding="utf-8")

# Gradle resValue overrides strings.xml for each build type. Patch both variants
# so the launcher label is correct in debug and release APKs.
gradle_file = Path("upstream/Amethyst-Android/app_pojavlauncher/build.gradle")
gradle_text = gradle_file.read_text(encoding="utf-8")
gradle_text, debug_name_count = re.subn(
    r'(resValue\s+"string",\s+"app_name",\s+)"(?:Amethyst \(Debug\)|NovaReal Launcher)"',
    r'\1"NovaReal Launcher"',
    gradle_text,
)
gradle_text, debug_short_count = re.subn(
    r'(resValue\s+"string",\s+"app_short_name",\s+)"(?:Amethyst \(Debug\)|NovaReal Launcher)"',
    r'\1"NovaReal Launcher"',
    gradle_text,
)
gradle_text, release_name_count = re.subn(
    r'(resValue\s+"string",\s+"app_name",\s+)"(?:Amethyst|NovaReal Launcher)"',
    r'\1"NovaReal Launcher"',
    gradle_text,
)
gradle_text, release_short_count = re.subn(
    r'(resValue\s+"string",\s+"app_short_name",\s+)"(?:Amethyst|NovaReal Launcher)"',
    r'\1"NovaReal Launcher"',
    gradle_text,
)
if (debug_name_count, debug_short_count, release_name_count, release_short_count) != (1, 1, 1, 1):
    raise SystemExit("Could not patch all Gradle app label overrides")
gradle_file.write_text(gradle_text, encoding="utf-8")

# Install the NovaReal vector artwork and adaptive launcher icons.
drawable_dir = ROOT / "res/drawable"
drawable_dir.mkdir(parents=True, exist_ok=True)
(drawable_dir / "novareal_logo.xml").write_text(
    Path("branding/novareal_logo.xml").read_text(encoding="utf-8"), encoding="utf-8"
)
(drawable_dir / "alexor_menu_card.xml").write_text(
    Path("branding/alexor_menu_card.xml").read_text(encoding="utf-8"), encoding="utf-8"
)

(drawable_dir / "novareal_minecraft_background.xml").write_text(
    Path("branding/novareal_minecraft_background.xml").read_text(encoding="utf-8"), encoding="utf-8"
)

adaptive = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/novareal_icon_background" />
    <foreground android:drawable="@drawable/novareal_logo" />
</adaptive-icon>
"""
for icon_name in ("ic_launcher.xml", "ic_launcher_round.xml"):
    icon_path = ROOT / "res/mipmap-anydpi-v26" / icon_name
    if not icon_path.exists():
        raise SystemExit(f"Adaptive icon resource missing: {icon_path}")
    icon_path.write_text(adaptive, encoding="utf-8")

# Keep the palette definitions deterministic and idempotent.
colors = ROOT / "res/values/colors.xml"
ct = colors.read_text(encoding="utf-8")
palette = {
    "novareal_icon_background": "#101522",
    "alexor_surface": "#171B27",
    "alexor_surface_pressed": "#252D40",
    "alexor_border": "#39445D",
    "alexor_accent": "#8B7CFF",
    "alexor_text_primary": "#F7F8FF",
    "alexor_text_secondary": "#AAB3C8",
}
for name, value in palette.items():
    line = f'    <color name="{name}">{value}</color>'
    pattern = rf'\s*<color\s+name="{name}"[^>]*>.*?</color>'
    if re.search(pattern, ct):
        ct = re.sub(pattern, "\n" + line, ct, count=1)
    else:
        ct = ct.replace("</resources>", line + "\n</resources>")
colors.write_text(ct, encoding="utf-8")

# Make the two launcher entry activities open in landscape.
manifest = ROOT / "AndroidManifest.xml"
mt = manifest.read_text(encoding="utf-8")
for activity in (".TestStorageActivity", ".LauncherActivity"):
    match = re.search(r'<activity\b[^>]*android:name="' + re.escape(activity) + r'"[^>]*>', mt, re.S)
    if not match:
        raise SystemExit(f"Manifest activity not found: {activity}")
    tag = match.group(0)
    if "android:screenOrientation=" not in tag:
        if tag.endswith("/>"):
            updated = tag[:-2] + '\n            android:screenOrientation="landscape" />'
        else:
            updated = tag[:-1] + '\n            android:screenOrientation="landscape">'
        mt = mt[:match.start()] + updated + mt[match.end():]
manifest.write_text(mt, encoding="utf-8")

# Style launcher menu buttons consistently.
styles = ROOT / "res/values/styles.xml"
st = styles.read_text(encoding="utf-8")
style_pattern = r'(<style name="LauncherMenuButton\.Universal"[^>]*>)(.*?)(</style>)'
match = re.search(style_pattern, st, re.S)
if not match:
    raise SystemExit("LauncherMenuButton.Universal style anchor missing")
body = match.group(2)
items = (
    '<item name="android:background">@drawable/alexor_menu_card</item>',
    '<item name="android:textColor">@color/alexor_text_primary</item>',
    '<item name="android:textAllCaps">false</item>',
)
for item in items:
    name = re.search(r'name="([^"]+)"', item).group(1)
    body = re.sub(r'<item\s+name="' + re.escape(name) + r'">.*?</item>', '', body)
    body += "\n        " + item
st = st[:match.start(2)] + body + st[match.end(2):]
styles.write_text(st, encoding="utf-8")

print("NovaReal landscape-first branding, menu layout, app labels and adaptive icons applied.")

# Add a clear ANTI-LAG ULTRA heading to the existing video settings.
# This groups existing renderer/performance preferences only; it adds no fake controls
# and does not alter Minecraft ownership, account authentication, or download checks.
video_prefs = ROOT / "res/xml/pref_video.xml"
video_text = video_prefs.read_text(encoding="utf-8")
old_category = '<PreferenceCategory android:title="@string/preference_category_video" >'
new_category = '<PreferenceCategory android:title="ANTI-LAG ULTRA" >'
if old_category in video_text:
    video_text = video_text.replace(old_category, new_category, 1)
elif new_category not in video_text:
    raise SystemExit("Video settings category anchor not found; refusing partial patch")
video_prefs.write_text(video_text, encoding="utf-8")

print("NovaReal branding and ANTI-LAG ULTRA heading applied; original Amethyst account/download checks preserved.")

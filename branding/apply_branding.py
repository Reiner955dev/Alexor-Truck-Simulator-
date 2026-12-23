#!/usr/bin/env python3
"""Apply NovaReal's visual layer to the checked-out Amethyst Android submodule.

Fail closed: if upstream layout anchors change, stop the build instead of
silently producing a partially branded or broken launcher.
"""
from pathlib import Path

ROOT = Path("upstream/Amethyst-Android/app_pojavlauncher/src/main")
LAYOUTS = [
    ROOT / "res/layout/fragment_launcher.xml",
    ROOT / "res/layout-land/fragment_launcher.xml",
]

HEADER = """            <ImageView
                android:id="@+id/novareal_brand_logo"
                android:layout_width="44dp"
                android:layout_height="44dp"
                android:layout_marginStart="22dp"
                android:layout_marginTop="17dp"
                android:contentDescription="NovaReal Launcher"
                android:src="@drawable/novareal_logo"
                app:layout_constraintStart_toStartOf="parent"
                app:layout_constraintTop_toTopOf="parent" />

            <TextView
                android:id="@+id/novareal_brand_title"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_marginStart="12dp"
                android:layout_marginTop="17dp"
                android:layout_marginEnd="22dp"
                android:text="NOVAREAL  /  JAVA EDITION"
                android:textColor="@color/alexor_text_primary"
                android:textSize="22sp"
                android:textStyle="bold"
                android:letterSpacing="0.06"
                app:layout_constraintStart_toEndOf="@id/novareal_brand_logo"
                app:layout_constraintEnd_toEndOf="parent"
                app:layout_constraintTop_toTopOf="parent" />

            <TextView
                android:id="@+id/novareal_brand_subtitle"
                android:layout_width="0dp"
                android:layout_height="wrap_content"
                android:layout_marginStart="12dp"
                android:layout_marginTop="5dp"
                android:layout_marginEnd="22dp"
                android:text="MINECRAFT JAVA · ANDROID · SMART PERFORMANCE"
                android:textColor="@color/alexor_text_secondary"
                android:textSize="10sp"
                android:letterSpacing="0.06"
                app:layout_constraintStart_toEndOf="@id/novareal_brand_logo"
                app:layout_constraintEnd_toEndOf="parent"
                app:layout_constraintTop_toBottomOf="@id/novareal_brand_title" />
"""

for path in LAYOUTS:
    text = path.read_text(encoding="utf-8")
    if "novareal_brand_title" in text:
        continue
    anchor = '<com.kdt.mcgui.LauncherMenuButton\n'
    if anchor not in text:
        raise SystemExit(f"Expected launcher menu anchor missing: {path}")
    text = text.replace(anchor, HEADER + "\n\t\t\t" + anchor, 1)
    old = 'app:layout_constraintTop_toTopOf="parent"'
    # Move the first menu item below the brand header, not the social divider.
    pos = text.find('android:id="@+id/news_button"')
    if pos < 0:
        raise SystemExit(f"news_button missing: {path}")
    tail = text[pos:]
    idx = tail.find(old)
    if idx < 0:
        raise SystemExit(f"news_button top constraint missing: {path}")
    tail = tail[:idx] + 'app:layout_constraintTop_toBottomOf="@id/novareal_brand_subtitle"' + tail[idx + len(old):]
    text = text[:pos] + tail
    path.write_text(text, encoding="utf-8")

# Set the installed Android app name in the default locale.
strings = ROOT / "res/values/strings.xml"
stx = strings.read_text(encoding="utf-8")
for key, label in (("app_name", "NovaReal Launcher"), ("app_short_name", "NovaReal")):
    old_label = f'<string name="{key}" translatable="false">Amethyst</string>'
    new_label = f'<string name="{key}" translatable="false">{label}</string>'
    if old_label in stx:
        stx = stx.replace(old_label, new_label, 1)
    elif new_label not in stx:
        raise SystemExit(f"Expected {key} resource anchor missing")
strings.write_text(stx, encoding="utf-8")

# Install the NovaReal vector logo and Android 8+ adaptive launcher icons.
drawable_dir = ROOT / "res/drawable"
drawable_dir.mkdir(parents=True, exist_ok=True)
logo_src = Path("branding/novareal_logo.xml")
(drawable_dir / "novareal_logo.xml").write_text(logo_src.read_text(encoding="utf-8"), encoding="utf-8")

for icon_name in ("ic_launcher.xml", "ic_launcher_round.xml"):
    icon_path = ROOT / "res/mipmap-anydpi-v26" / icon_name
    if not icon_path.exists():
        raise SystemExit(f"Adaptive launcher icon resource missing: {icon_path}")
    icon_path.write_text("""<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/novareal_icon_background" />
    <foreground android:drawable="@drawable/novareal_logo" />
</adaptive-icon>
""", encoding="utf-8")

# Install the custom ripple drawable into Android resources.
drawable_src = Path("branding/alexor_menu_card.xml")
drawable_dir = ROOT / "res/drawable"
drawable_dir.mkdir(parents=True, exist_ok=True)
(drawable_dir / "alexor_menu_card.xml").write_text(drawable_src.read_text(encoding="utf-8"), encoding="utf-8")

colors = ROOT / "res/values/colors.xml"
ct = colors.read_text(encoding="utf-8")
if "alexor_surface" not in ct:
    ct = ct.replace("</resources>", """
    <!-- NovaReal premium launcher palette -->
    <color name="alexor_surface">#171B27</color>
    <color name="novareal_icon_background">#101522</color>
    <color name="alexor_surface_pressed">#252D40</color>
    <color name="alexor_border">#39445D</color>
    <color name="alexor_accent">#8B7CFF</color>
    <color name="alexor_text_primary">#F7F8FF</color>
    <color name="alexor_text_secondary">#AAB3C8</color>
</resources>""")
    colors.write_text(ct, encoding="utf-8")

styles = ROOT / "res/values/styles.xml"
st = styles.read_text(encoding="utf-8")
old = """    <style name="LauncherMenuButton.Universal" parent="LauncherMenuButton">
        <item name="android:layout_height">@dimen/_66sdp</item>
    </style>"""
new = """    <style name="LauncherMenuButton.Universal" parent="LauncherMenuButton">
        <item name="android:layout_height">@dimen/_66sdp</item>
        <item name="android:background">@drawable/alexor_menu_card</item>
        <item name="android:textColor">@color/alexor_text_primary</item>
        <item name="android:paddingStart">18dp</item>
        <item name="android:paddingEnd">18dp</item>
        <item name="android:textAllCaps">false</item>
        <item name="android:letterSpacing">0.01</item>
    </style>"""
if old in st and "alexor_menu_card" not in st:
    st = st.replace(old, new)
    styles.write_text(st, encoding="utf-8")
elif "alexor_menu_card" not in st:
    raise SystemExit("LauncherMenuButton.Universal style anchor missing")

print("NovaReal visual layer applied to both launcher orientations.")

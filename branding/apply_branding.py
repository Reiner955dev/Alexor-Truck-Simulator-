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
    r'(resValue\s+"string",\s+"app_name",\s+)"Amethyst \(Debug\)"',
    r'\1"NovaReal Launcher"',
    gradle_text,
)
gradle_text, debug_short_count = re.subn(
    r'(resValue\s+"string",\s+"app_short_name",\s+)"Amethyst \(Debug\)"',
    r'\1"NovaReal Launcher"',
    gradle_text,
)
gradle_text, release_name_count = re.subn(
    r'(resValue\s+"string",\s+"app_name",\s+)"Amethyst"',
    r'\1"NovaReal Launcher"',
    gradle_text,
)
gradle_text, release_short_count = re.subn(
    r'(resValue\s+"string",\s+"app_short_name",\s+)"Amethyst"',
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

# Restore the intended offline/local-account flow. Creating a local username
# must not be gated by ownership of Minecraft Java on a Microsoft account.
auth_select = Path("upstream/Amethyst-Android/app_pojavlauncher/src/main/java/net/kdt/pojavlaunch/fragments/SelectAuthFragment.java")
auth_text = auth_select.read_text(encoding="utf-8")
old_local_click = 'mLocalButton.setOnClickListener(v -> hasNoOnlineProfileDialog(requireActivity(), () -> Tools.swapFragment(requireActivity(), LocalLoginFragment.class, LocalLoginFragment.TAG, null)));'
new_local_click = 'mLocalButton.setOnClickListener(v -> Tools.swapFragment(requireActivity(), LocalLoginFragment.class, LocalLoginFragment.TAG, null));'
if old_local_click in auth_text:
    auth_text = auth_text.replace(old_local_click, new_local_click, 1)
elif new_local_click not in auth_text:
    raise SystemExit("Local account selection handler anchor not found")
auth_text = auth_text.replace('import static net.kdt.pojavlaunch.Tools.hasNoOnlineProfileDialog;\n\n', '')
auth_select.write_text(auth_text, encoding="utf-8")

local_login = Path("upstream/Amethyst-Android/app_pojavlauncher/src/main/java/net/kdt/pojavlaunch/fragments/LocalLoginFragment.java")
local_text = local_login.read_text(encoding="utf-8")
local_text = local_text.replace('import static net.kdt.pojavlaunch.Tools.hasOnlineProfile;\n\n', '')
old_guard = '''        // This is overkill but meh
        if (!hasOnlineProfile()){
            Tools.swapFragment(requireActivity(), MainMenuFragment.class, MainMenuFragment.TAG, null);
        }
'''
if old_guard in local_text:
    local_text = local_text.replace(old_guard, '', 1)
elif 'if (!hasOnlineProfile())' in local_text:
    raise SystemExit("Unexpected local-login account guard; refusing unsafe partial patch")
local_login.write_text(local_text, encoding="utf-8")


# Allow a local profile to install a missing version when internet is available.
downloader = Path("upstream/Amethyst-Android/app_pojavlauncher/src/main/java/net/kdt/pojavlaunch/tasks/MinecraftDownloader.java")
dt = downloader.read_text(encoding="utf-8")
start = dt.find("                if(isLocalProfile || !isOnline) {")
end_marker = "                }\n            }catch (Exception e) {"
end = dt.find(end_marker, start)
if start < 0 or end < 0:
    raise SystemExit("MinecraftDownloader version-check block not found; refusing partial patch")
replacement = """                if (isLocalProfile || !isOnline) {
                    try {
                        File json = new File(Tools.DIR_HOME_VERSION,
                                realVersion + File.separator + realVersion + ".json");
                        if (!json.isFile() || !json.canRead() || json.length() == 0) {
                            throw new FileNotFoundException("Missing version metadata: " + json);
                        }
                        JMinecraftVersionList.Version installed = Tools.GLOBAL_GSON.fromJson(
                                Tools.read(json.getAbsolutePath()), JMinecraftVersionList.Version.class);
                        if (installed == null) throw new IOException("Invalid version metadata: " + json);
                        if (Tools.isValidString(installed.inheritsFrom)) {
                            File parent = new File(Tools.DIR_HOME_VERSION, installed.inheritsFrom
                                    + File.separator + installed.inheritsFrom + ".json");
                            if (!parent.isFile() || !parent.canRead() || parent.length() == 0) {
                                throw new FileNotFoundException("Missing inherited version metadata: " + parent);
                            }
                        }
                        listener.onDownloadDone();
                    } catch (Exception missingVersion) {
                        if (!isOnline) throw new IOException("Minecraft " + realVersion
                                + " is not installed completely. Connect to the internet to install it.", missingVersion);
                        JMinecraftVersionList.Version installInfo = version != null ? version
                                : AsyncMinecraftDownloader.getListedVersion(
                                        AsyncMinecraftDownloader.normalizeVersionId(realVersion));
                        if (installInfo == null) throw new IOException(
                                "Version " + realVersion + " is absent from the official version manifest.", missingVersion);
                        downloadGame(activity, installInfo, realVersion);
                        listener.onDownloadDone();
                    }
                } else {
                    JMinecraftVersionList.Version installInfo = version != null ? version
                            : AsyncMinecraftDownloader.getListedVersion(
                                    AsyncMinecraftDownloader.normalizeVersionId(realVersion));
                    if (installInfo == null) throw new IOException(
                            "Version " + realVersion + " is absent from the official version manifest.");
                    downloadGame(activity, installInfo, realVersion);
                    listener.onDownloadDone();
                }"""
dt = dt.substring(0, start) + replacement + dt.substring(end);
downloader.write_text(dt, encoding="utf-8")

print("Missing Minecraft versions install automatically when online; offline mode requires complete local files.")

print("Local/offline account creation no longer requires a Microsoft-owned Java account.")

import json
import os
import re
import shutil
import subprocess

with open("ADMOB_CONFIG.json", "r", encoding="utf-8") as f:
    cfg = json.load(f)

pkg_id = cfg["package_id"].strip()
app_name = cfg["app_name"].strip()
admob_app_id = cfg["admob_app_id"].strip()
ver_name = str(cfg.get("version_name", "1.0.0"))
ver_code = int(cfg.get("version_code", 1))

# Backup our production main.dart
shutil.copy("lib/main.dart", "/tmp/main_backup.dart")

# Generate fresh Flutter Android scaffolding with latest Gradle & Android SDK
org = ".".join(pkg_id.split(".")[:-1]) or "com.emirescue"
subprocess.check_call([
    "flutter", "create",
    "--platforms=android",
    "--org", org,
    "--project-name", "emi_rescue_india",
    "."
])

# Restore production main.dart
shutil.copy("/tmp/main_backup.dart", "lib/main.dart")

# Update pubspec.yaml version
with open("pubspec.yaml", "r", encoding="utf-8") as f:
    pub = f.read()
pub = re.sub(r"^version:.*$", f"version: {ver_name}+{ver_code}", pub, flags=re.M)
with open("pubspec.yaml", "w", encoding="utf-8") as f:
    f.write(pub)

# Install required production packages
subprocess.check_call(["flutter", "pub", "add", "google_mobile_ads", "shared_preferences"])

# Configure custom launcher icon from assets/app_icon.png
if os.path.exists("assets/app_icon.png"):
    try:
        subprocess.check_call(["flutter", "pub", "add", "--dev", "flutter_launcher_icons"])
        icon_yaml = (
            "\nflutter_launcher_icons:\n"
            "  android: true\n"
            "  ios: false\n"
            '  image_path: "assets/app_icon.png"\n'
            '  adaptive_icon_background: "#0B1F2A"\n'
            '  adaptive_icon_foreground: "assets/app_icon.png"\n'
        )
        with open("pubspec.yaml", "a", encoding="utf-8") as f:
            f.write(icon_yaml)
        subprocess.check_call(["dart", "run", "flutter_launcher_icons"])
    except Exception as exc:
        print("Launcher icon step skipped:", exc)

# Patch AndroidManifest.xml with App Name, Internet Permission & AdMob App ID
manifest_path = "android/app/src/main/AndroidManifest.xml"
with open(manifest_path, "r", encoding="utf-8") as f:
    m = f.read()

m = re.sub(r'android:label="[^"]*"', f'android:label="{app_name}"', m, count=1)
if "android.permission.INTERNET" not in m:
    m = m.replace(
        "<application",
        '<uses-permission android:name="android.permission.INTERNET"/>\n    <application',
        1,
    )

admob_meta = (
    '        <meta-data\n'
    '            android:name="com.google.android.gms.ads.APPLICATION_ID"\n'
    f'            android:value="{admob_app_id}"/>\n'
    '    </application>'
)
if "com.google.android.gms.ads.APPLICATION_ID" not in m:
    m = m.replace("</application>", admob_meta, 1)

with open(manifest_path, "w", encoding="utf-8") as f:
    f.write(m)

# Patch build.gradle.kts (or build.gradle) for applicationId, minSdk = 24, and optional Play Store release signing
kts_path = "android/app/build.gradle.kts"
groovy_path = "android/app/build.gradle"
gradle_path = kts_path if os.path.exists(kts_path) else groovy_path

with open(gradle_path, "r", encoding="utf-8") as f:
    g = f.read()

g = re.sub(r'applicationId\s*=\s*"[^"]*"', f'applicationId = "{pkg_id}"', g)
g = re.sub(r'applicationId\s+"[^"]*"', f'applicationId "{pkg_id}"', g)
g = re.sub(r'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 24', g)
g = re.sub(r'minSdkVersion\s+flutter\.minSdkVersion', 'minSdkVersion 24', g)

if os.environ.get("HAS_KEYSTORE") == "true":
    if gradle_path.endswith(".kts"):
        signing_cfg = (
            '    signingConfigs {\n'
            '        create("release") {\n'
            '            keyAlias = System.getenv("KEY_ALIAS") ?: "upload"\n'
            '            keyPassword = System.getenv("KEY_PASSWORD") ?: ""\n'
            '            storeFile = file("upload-keystore.jks")\n'
            '            storePassword = System.getenv("KEYSTORE_PASSWORD") ?: ""\n'
            '        }\n'
            '    }\n\n'
            '    buildTypes {'
        )
        g = g.replace("buildTypes {", signing_cfg, 1)
        g = g.replace(
            'signingConfig = signingConfigs.getByName("debug")',
            'signingConfig = signingConfigs.getByName("release")',
            1,
        )
    else:
        signing_cfg = (
            '    signingConfigs {\n'
            '        release {\n'
            '            keyAlias System.getenv("KEY_ALIAS") ?: "upload"\n'
            '            keyPassword System.getenv("KEY_PASSWORD") ?: ""\n'
            '            storeFile file("upload-keystore.jks")\n'
            '            storePassword System.getenv("KEYSTORE_PASSWORD") ?: ""\n'
            '        }\n'
            '    }\n\n'
            '    buildTypes {'
        )
        g = g.replace("buildTypes {", signing_cfg, 1)
        g = g.replace(
            "signingConfig signingConfigs.debug",
            "signingConfig signingConfigs.release",
            1,
        )

with open(gradle_path, "w", encoding="utf-8") as f:
    f.write(g)

# Export AdMob Unit IDs to GITHUB_ENV
with open(os.environ["GITHUB_ENV"], "a", encoding="utf-8") as ef:
    ef.write(f"ADMOB_BANNER_ID={cfg['admob_banner_id']}\n")
    ef.write(f"ADMOB_INTERSTITIAL_ID={cfg['admob_interstitial_id']}\n")
    ef.write(f"ADMOB_REWARDED_ID={cfg['admob_rewarded_id']}\n")

print("Android project configured successfully for", pkg_id)

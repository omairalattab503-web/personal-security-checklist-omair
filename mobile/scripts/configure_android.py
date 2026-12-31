"""Patch generated Flutter Android project files with NEXARYX settings & hardening."""

import pathlib
import re
import textwrap


def patch_manifest() -> pathlib.Path:
    manifest_path = pathlib.Path("android/app/src/main/AndroidManifest.xml")
    if not manifest_path.exists():
        raise SystemExit(f"Missing {manifest_path}")

    manifest = manifest_path.read_text(encoding="utf-8")

    # Add INTERNET permission for opening external references cleanly
    if "android.permission.INTERNET" not in manifest:
        manifest = manifest.replace(
            "<application",
            '    <uses-permission android:name="android.permission.INTERNET"/>\n    <application',
            1,
        )

    # Set display name and harden application flags
    manifest = re.sub(
        r'android:label="[^"]*"',
        'android:label="NEXARYX"',
        manifest,
        count=1,
    )
    for attr, val in (("android:allowBackup", "false"), ("android:usesCleartextTraffic", "false")):
        if f"{attr}=" in manifest:
            manifest = re.sub(rf'{attr}="[^"]*"', f'{attr}="{val}"', manifest, count=1)
        else:
            manifest = manifest.replace("<application", f'<application\n        {attr}="{val}"', 1)

    # Ensure Android 11+ <queries> allows url_launcher to open https/http/mailto links
    if 'android:scheme="https"' not in manifest:
        queries_intents = textwrap.dedent("""\
            <intent>
                <action android:name="android.intent.action.VIEW" />
                <data android:scheme="https" />
            </intent>
            <intent>
                <action android:name="android.intent.action.VIEW" />
                <data android:scheme="http" />
            </intent>
            <intent>
                <action android:name="android.intent.action.SENDTO" />
                <data android:scheme="mailto" />
            </intent>""")
        if "<queries>" in manifest:
            manifest = manifest.replace("<queries>", "<queries>\n" + queries_intents, 1)
        else:
            manifest = manifest.replace(
                "</manifest>",
                f"    <queries>\n{queries_intents}\n    </queries>\n</manifest>",
                1,
            )

    manifest_path.write_text(manifest, encoding="utf-8")
    return manifest_path


def write_proguard() -> pathlib.Path:
    proguard = pathlib.Path("android/app/proguard-rules.pro")
    proguard.write_text(
        textwrap.dedent("""\
        # Flutter wrapper & plugins
        -keep class io.flutter.app.** { *; }
        -keep class io.flutter.plugin.** { *; }
        -keep class io.flutter.util.** { *; }
        -keep class io.flutter.view.** { *; }
        -keep class io.flutter.** { *; }
        -keep class io.flutter.plugins.** { *; }

        # Silence unused Play Core warnings
        -dontwarn com.google.android.play.core.**
        """),
        encoding="utf-8",
    )
    return proguard


def patch_gradle() -> pathlib.Path:
    kts_path = pathlib.Path("android/app/build.gradle.kts")
    groovy_path = pathlib.Path("android/app/build.gradle")

    if kts_path.exists():
        txt = kts_path.read_text(encoding="utf-8")

        if "java.util.Properties" not in txt:
            txt = (
                "import java.io.FileInputStream\n"
                "import java.util.Properties\n\n"
                + txt
            )

        if "keystoreProperties" not in txt:
            loader = textwrap.dedent("""\
            val keystoreProperties = Properties()
            val keystorePropertiesFile = rootProject.file("key.properties")
            val hasReleaseKeystore = keystorePropertiesFile.exists()
            if (hasReleaseKeystore) {
                FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
            }

            """)
            txt = txt.replace("android {", loader + "android {", 1)

        txt = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 23", txt)

        if "signingConfigs {" not in txt:
            signing_block = textwrap.dedent("""\
                signingConfigs {
                    if (hasReleaseKeystore) {
                        create("release") {
                            keyAlias = keystoreProperties.getProperty("keyAlias")
                            keyPassword = keystoreProperties.getProperty("keyPassword")
                            storeFile = file(keystoreProperties.getProperty("storeFile"))
                            storePassword = keystoreProperties.getProperty("storePassword")
                        }
                    }
                }
            """)
            txt = re.sub(r"(\n\s*buildTypes\s*\{)", "\n" + signing_block + r"\1", txt, count=1)

        # Wire signingConfig & R8 shrinking unambiguously in release buildType
        if "isMinifyEnabled" not in txt:
            patched_release = (
                r'\1signingConfig = if (hasReleaseKeystore) '
                r'signingConfigs.getByName("release") '
                r'else signingConfigs.getByName("debug")'
                "\n            isMinifyEnabled = true"
                "\n            isShrinkResources = true"
                "\n            proguardFiles("
                '\n                getDefaultProguardFile("proguard-android-optimize.txt"),'
                '\n                "proguard-rules.pro"'
                "\n            )"
            )
            txt_new, count = re.subn(
                r'(getByName\("release"\)\s*\{[^}]*?)signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
                patched_release,
                txt,
                count=1,
            )
            if count == 0:
                txt_new, count = re.subn(
                    r'(getByName\("release"\)\s*\{)',
                    r"\1\n            " + patched_release.lstrip(r"\1"),
                    txt,
                    count=1,
                )
            if count == 0:
                raise SystemExit("Failed to patch release buildType in build.gradle.kts")
            txt = txt_new

        kts_path.write_text(txt, encoding="utf-8")
        return kts_path

    if groovy_path.exists():
        txt = groovy_path.read_text(encoding="utf-8")
        if "keystoreProperties" not in txt:
            loader = textwrap.dedent("""\
            def keystoreProperties = new Properties()
            def keystorePropertiesFile = rootProject.file('key.properties')
            def hasReleaseKeystore = keystorePropertiesFile.exists()
            if (hasReleaseKeystore) {
                keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
            }

            """)
            txt = loader + txt

        txt = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 23", txt)
        txt = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 23", txt)

        if "signingConfigs {" not in txt:
            signing_block = textwrap.dedent("""\
                signingConfigs {
                    release {
                        if (hasReleaseKeystore) {
                            keyAlias keystoreProperties['keyAlias']
                            keyPassword keystoreProperties['keyPassword']
                            storeFile file(keystoreProperties['storeFile'])
                            storePassword keystoreProperties['storePassword']
                        }
                    }
                }
            """)
            txt = re.sub(r"(\n\s*buildTypes\s*\{)", "\n" + signing_block + r"\1", txt, count=1)

        if "minifyEnabled" not in txt:
            txt_new, count = re.subn(
                r"(release\s*\{[^}]*?)signingConfig\s+signingConfigs\.debug",
                (
                    r"\1signingConfig hasReleaseKeystore ? signingConfigs.release : signingConfigs.debug\n"
                    r"            minifyEnabled true\n"
                    r"            shrinkResources true\n"
                    r"            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'"
                ),
                txt,
                count=1,
            )
            if count == 0:
                raise SystemExit("Failed to patch release buildType in build.gradle")
            txt = txt_new

        groovy_path.write_text(txt, encoding="utf-8")
        return groovy_path

    raise SystemExit("No Android app Gradle file found")


def main() -> None:
    manifest = patch_manifest()
    proguard = write_proguard()
    gradle = patch_gradle()
    print(f"Configured Android successfully: {manifest}, {proguard}, {gradle}")


if __name__ == "__main__":
    main()

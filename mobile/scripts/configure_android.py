"""Patch generated Flutter Android project files with NEXARYX settings, hardening, and auto-updater bridge."""

import os
import pathlib
import re
import textwrap


def patch_manifest() -> pathlib.Path:
    manifest_path = pathlib.Path("android/app/src/main/AndroidManifest.xml")
    if not manifest_path.exists():
        raise SystemExit(f"Missing {manifest_path}")

    manifest = manifest_path.read_text(encoding="utf-8")
    is_play_build = os.environ.get("CYBERELLE_PLAY_BUILD", "false").lower() == "true"

    # Permissions needed for online auto-update, reconnect detection, APK install prompt, and biometrics.
    # For Google Play builds (`CYBERELLE_PLAY_BUILD=true`), omit REQUEST_INSTALL_PACKAGES.
    permissions = [
        "android.permission.INTERNET",
        "android.permission.ACCESS_NETWORK_STATE",
        "android.permission.USE_BIOMETRIC",
    ]
    if not is_play_build:
        permissions.append("android.permission.REQUEST_INSTALL_PACKAGES")
    else:
        manifest = re.sub(
            r'\s*<uses-permission\s+android:name="android\.permission\.REQUEST_INSTALL_PACKAGES"\s*/>',
            "",
            manifest,
        )
    missing_perms = [
        f'    <uses-permission android:name="{perm}"/>'
        for perm in permissions
        if perm not in manifest
    ]
    if missing_perms:
        manifest = manifest.replace(
            "<application",
            "\n".join(missing_perms) + "\n    <application",
            1,
        )

    manifest = re.sub(
        r'android:label="[^"]*"',
        'android:label="CYBERELLE"',
        manifest,
        count=1,
    )
    for attr, val in (
        ("android:allowBackup", "false"),
        ("android:usesCleartextTraffic", "false"),
        ("android:networkSecurityConfig", "@xml/network_security_config"),
        ("android:dataExtractionRules", "@xml/data_extraction_rules"),
        ("android:fullBackupContent", "@xml/backup_rules"),
    ):
        if f"{attr}=" in manifest:
            manifest = re.sub(rf'{attr}="[^"]*"', f'{attr}="{val}"', manifest, count=1)
        else:
            manifest = manifest.replace("<application", f'<application\n        {attr}="{val}"', 1)

    # Register FileProvider for secure content:// APK installation URIs (DIRECT builds only).
    if not is_play_build and "androidx.core.content.FileProvider" not in manifest:
        provider_xml = textwrap.dedent("""\
                <provider
                    android:name="androidx.core.content.FileProvider"
                    android:authorities="${applicationId}.fileprovider"
                    android:exported="false"
                    android:grantUriPermissions="true">
                    <meta-data
                        android:name="android.support.FILE_PROVIDER_PATHS"
                        android:resource="@xml/file_paths" />
                </provider>
            </application>""")
        manifest = manifest.replace("</application>", provider_xml, 1)
    elif is_play_build and "androidx.core.content.FileProvider" in manifest:
        manifest = re.sub(
            r'\s*<provider\s+android:name="androidx\.core\.content\.FileProvider"[\s\S]*?</provider>',
            "",
            manifest,
        )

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
            </intent>
            <intent>
                <action android:name="android.intent.action.DIAL" />
                <data android:scheme="tel" />
            </intent>
            <intent>
                <action android:name="android.intent.action.SENDTO" />
                <data android:scheme="sms" />
            </intent>
            <intent>
                <action android:name="android.intent.action.SENDTO" />
                <data android:scheme="smsto" />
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


def write_file_paths() -> list[pathlib.Path]:
    xml_dir = pathlib.Path("android/app/src/main/res/xml")
    xml_dir.mkdir(parents=True, exist_ok=True)
    is_play_build = os.environ.get("CYBERELLE_PLAY_BUILD", "false").lower() == "true"
    fp_path = xml_dir / "file_paths.xml"
    written: list[pathlib.Path] = []
    if not is_play_build:
        fp_path.write_text(
            textwrap.dedent("""\
            <?xml version="1.0" encoding="utf-8"?>
            <paths xmlns:android="http://schemas.android.com/apk/res/android">
                <cache-path name="updates" path="updates/" />
            </paths>
            """),
            encoding="utf-8",
        )
        written.append(fp_path)
    elif fp_path.exists():
        fp_path.unlink()
    nsc_path = xml_dir / "network_security_config.xml"
    nsc_path.write_text(
        textwrap.dedent("""\
        <?xml version="1.0" encoding="utf-8"?>
        <network-security-config>
            <base-config cleartextTrafficPermitted="false">
                <trust-anchors>
                    <certificates src="system" />
                </trust-anchors>
            </base-config>
        </network-security-config>
        """),
        encoding="utf-8",
    )
    der_path = xml_dir / "data_extraction_rules.xml"
    der_path.write_text(
        textwrap.dedent("""\
        <?xml version="1.0" encoding="utf-8"?>
        <data-extraction-rules>
            <cloud-backup>
                <exclude domain="root" path="." />
            </cloud-backup>
            <device-transfer>
                <exclude domain="root" path="." />
            </device-transfer>
        </data-extraction-rules>
        """),
        encoding="utf-8",
    )
    br_path = xml_dir / "backup_rules.xml"
    br_path.write_text(
        textwrap.dedent("""\
        <?xml version="1.0" encoding="utf-8"?>
        <full-backup-content>
            <exclude domain="root" path="." />
        </full-backup-content>
        """),
        encoding="utf-8",
    )
    return written + [nsc_path, der_path, br_path]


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

        # FileProvider for secure APK self-update URIs
        -keep class androidx.core.content.FileProvider { *; }

        # AndroidX BiometricPrompt for Cyber Guardian biometric unlock
        -keep class androidx.biometric.** { *; }

        # flutter_secure_storage (Android Keystore / Tink)
        -keep class com.it_nomads.fluttersecurestorage.** { *; }
        -keep class com.google.crypto.tink.** { *; }
        -dontwarn com.google.crypto.tink.**

        # Silence unused Play Core warnings
        -dontwarn com.google.android.play.core.**

        # Firebase / App Check / Play Integrity / Google Sign-In
        -keep class com.google.firebase.** { *; }
        -keep class com.google.android.gms.** { *; }
        -keep class com.google.android.play.core.integrity.** { *; }
        -dontwarn com.google.firebase.**
        -dontwarn com.google.android.gms.**
        """),
        encoding="utf-8",
    )
    return proguard


def _patch_kts(txt: str) -> str:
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
        txt = re.sub(r"(?m)^(android\s*\{)", loader + r"\1", txt, count=1)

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
        txt, sc_count = re.subn(r"(\n\s*buildTypes\s*\{)", "\n" + signing_block + r"\1", txt, count=1)
        if sc_count == 0:
            raise SystemExit("Failed to locate buildTypes block in build.gradle.kts:\n" + txt)

    if "isMinifyEnabled" not in txt:
        release_lines = (
            'signingConfig = if (hasReleaseKeystore) signingConfigs.getByName("release") '
            'else signingConfigs.getByName("debug")\n'
            '            isMinifyEnabled = true\n'
            '            isShrinkResources = true\n'
            '            proguardFiles(\n'
            '                getDefaultProguardFile("proguard-android-optimize.txt"),\n'
            '                "proguard-rules.pro"\n'
            '            )'
        )
        patterns_replace = [
            r'((?:getByName\("release"\)|release)\s*\{[^}]*?)signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
            r'((?:getByName\("release"\)|release)\s*\{[^}]*?)signingConfig\s*=\s*signingConfigs\["debug"\]',
        ]
        patched = False
        for pat in patterns_replace:
            txt_new, count = re.subn(pat, r"\1" + release_lines, txt, count=1)
            if count > 0:
                txt = txt_new
                patched = True
                break
        if not patched:
            txt_new, count = re.subn(
                r'(buildTypes\s*\{[\s\S]*?(?:getByName\("release"\)|release)\s*\{)',
                r"\1\n            " + release_lines,
                txt,
                count=1,
            )
            if count == 0:
                raise SystemExit("Failed to patch release buildType in build.gradle.kts:\n" + txt)
            txt = txt_new

    return txt


def patch_gradle() -> pathlib.Path:
    kts_path = pathlib.Path("android/app/build.gradle.kts")
    groovy_path = pathlib.Path("android/app/build.gradle")

    if kts_path.exists():
        txt = _patch_kts(kts_path.read_text(encoding="utf-8"))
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
                raise SystemExit("Failed to patch release buildType in build.gradle:\n" + txt)
            txt = txt_new

        groovy_path.write_text(txt, encoding="utf-8")
        return groovy_path

    raise SystemExit("No Android app Gradle file found")


def patch_main_activity() -> pathlib.Path:
    kt_files = list(pathlib.Path("android/app/src/main/kotlin").rglob("MainActivity.kt"))
    if not kt_files:
        kt_files = list(pathlib.Path("android/app/src/main/java").rglob("MainActivity.kt"))
    if not kt_files:
        raise SystemExit("MainActivity.kt not found")

    kt_path = kt_files[0]
    original = kt_path.read_text(encoding="utf-8")
    pkg_line = original.splitlines()[0].strip()
    if not pkg_line.startswith("package "):
        raise SystemExit(f"Unexpected MainActivity.kt package line: {pkg_line}")

    is_play_build_kt = "true" if os.environ.get("CYBERELLE_PLAY_BUILD", "false").lower() == "true" else "false"
    kt_path.write_text(
        textwrap.dedent(f"""\
        {pkg_line}

        import android.content.Context
        import android.content.Intent
        import android.content.pm.PackageInfo
        import android.content.pm.PackageManager
        import android.net.ConnectivityManager
        import android.net.Network
        import android.net.NetworkCapabilities
        import android.net.Uri
        import android.os.Build
        import android.os.Handler
        import android.os.Looper
        import android.provider.Settings
        import android.view.WindowManager
        import androidx.core.content.FileProvider
        import io.flutter.embedding.android.FlutterFragmentActivity
        import io.flutter.embedding.engine.FlutterEngine
        import io.flutter.plugin.common.EventChannel
        import io.flutter.plugin.common.MethodChannel
        import java.io.File
        import java.security.MessageDigest

        class MainActivity : FlutterFragmentActivity() {{
            companion object {{
                private const val IS_PLAY_BUILD = {is_play_build_kt}
            }}

            private val updaterChannel = "com.nexaryx.security/updater"
            private val connectivityChannel = "com.nexaryx.security/connectivity"
            private val screenSecurityChannel = "com.nexaryx.security/screen_security"
            private var networkCallback: ConnectivityManager.NetworkCallback? = null

            override fun configureFlutterEngine(flutterEngine: FlutterEngine) {{
                super.configureFlutterEngine(flutterEngine)
                val messenger = flutterEngine.dartExecutor.binaryMessenger

                MethodChannel(messenger, screenSecurityChannel).setMethodCallHandler {{ call, result ->
                    when (call.method) {{
                        "setSecureFlag" -> {{
                            val enabled = call.argument<Boolean>("enabled") ?: false
                            runOnUiThread {{
                                if (enabled) {{
                                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                                }} else {{
                                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                                }}
                            }}
                            result.success(true)
                        }}
                        else -> result.notImplemented()
                    }}
                }}

                MethodChannel(messenger, updaterChannel).setMethodCallHandler {{ call, result ->
                    when (call.method) {{
                        "getDeviceInfo" -> {{
                            val updatesDir = File(cacheDir, "updates")
                            if (!IS_PLAY_BUILD && !updatesDir.exists()) updatesDir.mkdirs()
                            result.success(
                                mapOf(
                                    "abis" to Build.SUPPORTED_ABIS.toList(),
                                    "cacheDir" to updatesDir.absolutePath,
                                    "sdkInt" to Build.VERSION.SDK_INT,
                                    "isPlayBuild" to IS_PLAY_BUILD
                                )
                            )
                        }}
                        "canRequestPackageInstalls" -> {{
                            if (IS_PLAY_BUILD) {{
                                result.success(false)
                                return@setMethodCallHandler
                            }}
                            val allowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                                packageManager.canRequestPackageInstalls()
                            result.success(allowed)
                        }}
                        "openInstallPermissionSettings" -> {{
                            if (IS_PLAY_BUILD) {{
                                result.error("PLAY_BUILD_DISABLED", "Self-update is disabled in Google Play builds", null)
                                return@setMethodCallHandler
                            }}
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {{
                                val intent = Intent(
                                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                    Uri.parse("package:$packageName")
                                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(intent)
                            }}
                            result.success(true)
                        }}
                        "installApk" -> {{
                            if (IS_PLAY_BUILD) {{
                                result.error("PLAY_BUILD_DISABLED", "Self-update is disabled in Google Play builds", null)
                                return@setMethodCallHandler
                            }}
                            val path = call.argument<String>("path")
                            if (path.isNullOrBlank()) {{
                                result.error("INVALID_PATH", "APK path is empty", null)
                                return@setMethodCallHandler
                            }}
                            try {{
                                val updatesRoot = File(cacheDir, "updates").canonicalFile
                                val apkFile = File(path).canonicalFile
                                if (
                                    !apkFile.isFile ||
                                    !apkFile.name.endsWith(".apk", ignoreCase = true) ||
                                    apkFile.length() <= 0L ||
                                    !apkFile.path.startsWith(updatesRoot.path + File.separator)
                                ) {{
                                    result.error("INVALID_FILE", "APK file is invalid or outside cache", null)
                                    return@setMethodCallHandler
                                }}
                                if (!verifyDownloadedApkIdentity(apkFile.absolutePath)) {{
                                    apkFile.delete()
                                    result.error("APK_VERIFICATION_FAILED", "APK package, version, or signing certificate mismatch", null)
                                    return@setMethodCallHandler
                                }}
                                val uri = FileProvider.getUriForFile(
                                    this,
                                    "$packageName.fileprovider",
                                    apkFile
                                )
                                val intent = Intent(Intent.ACTION_VIEW).apply {{
                                    setDataAndType(uri, "application/vnd.android.package-archive")
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                }}
                                startActivity(intent)
                                result.success(true)
                            }} catch (e: Exception) {{
                                result.error("INSTALL_ERROR", e.message, null)
                            }}
                        }}
                        else -> result.notImplemented()
                    }}
                }}

                EventChannel(messenger, connectivityChannel).setStreamHandler(
                    object : EventChannel.StreamHandler {{
                        override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {{
                            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N || events == null) return
                            unregisterNetworkCallback()
                            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
                            val mainHandler = Handler(Looper.getMainLooper())
                            val callback = object : ConnectivityManager.NetworkCallback() {{
                                override fun onAvailable(network: Network) {{
                                    val caps = cm.getNetworkCapabilities(network)
                                    if (caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) == true &&
                                        caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
                                    ) {{
                                        mainHandler.post {{ events.success(true) }}
                                    }}
                                }}

                                override fun onCapabilitiesChanged(
                                    network: Network,
                                    networkCapabilities: NetworkCapabilities
                                ) {{
                                    if (networkCapabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
                                        networkCapabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
                                    ) {{
                                        mainHandler.post {{ events.success(true) }}
                                    }}
                                }}
                            }}
                            networkCallback = callback
                            try {{
                                cm.registerDefaultNetworkCallback(callback)
                            }} catch (_: Exception) {{
                                networkCallback = null
                            }}
                        }}

                        override fun onCancel(arguments: Any?) {{
                            unregisterNetworkCallback()
                        }}
                    }}
                )
            }}

            private fun getActiveSigningSha256Set(info: PackageInfo): Set<String> {{
                val digests = mutableSetOf<String>()
                val md = MessageDigest.getInstance("SHA-256")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {{
                    val signingInfo = info.signingInfo ?: return emptySet()
                    // F-13: Require active APK content signers (reject rotated-out historical keys).
                    val sigs = signingInfo.apkContentsSigners
                    if (sigs != null) {{
                        for (sig in sigs) {{
                            digests.add(md.digest(sig.toByteArray()).joinToString("") {{ "%02x".format(it) }})
                        }}
                    }}
                }} else {{
                    @Suppress("DEPRECATION")
                    val sigs = info.signatures
                    if (sigs != null) {{
                        for (sig in sigs) {{
                            digests.add(md.digest(sig.toByteArray()).joinToString("") {{ "%02x".format(it) }})
                        }}
                    }}
                }}
                return digests
            }}

            private fun verifyDownloadedApkIdentity(apkPath: String): Boolean {{
                val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {{
                    PackageManager.GET_SIGNING_CERTIFICATES
                }} else {{
                    @Suppress("DEPRECATION")
                    PackageManager.GET_SIGNATURES
                }}
                val installed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {{
                    packageManager.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(flags.toLong()))
                }} else {{
                    @Suppress("DEPRECATION")
                    packageManager.getPackageInfo(packageName, flags)
                }}
                val archive = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {{
                    packageManager.getPackageArchiveInfo(apkPath, PackageManager.PackageInfoFlags.of(flags.toLong()))
                }} else {{
                    @Suppress("DEPRECATION")
                    packageManager.getPackageArchiveInfo(apkPath, flags)
                }} ?: return false

                if (archive.packageName != packageName) return false

                val installedVersion = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) installed.longVersionCode else @Suppress("DEPRECATION") installed.versionCode.toLong()
                val archiveVersion = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) archive.longVersionCode else @Suppress("DEPRECATION") archive.versionCode.toLong()
                if (archiveVersion <= installedVersion) return false

                val installedSigners = getActiveSigningSha256Set(installed)
                val archiveSigners = getActiveSigningSha256Set(archive)
                // F-13: Require exact active signer set equality.
                return installedSigners.isNotEmpty() && installedSigners == archiveSigners
            }}

            private fun unregisterNetworkCallback() {{
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
                val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
                networkCallback?.let {{
                    try {{
                        cm.unregisterNetworkCallback(it)
                    }} catch (_: Exception) {{
                    }}
                }}
                networkCallback = null
            }}

            override fun onDestroy() {{
                unregisterNetworkCallback()
                super.onDestroy()
            }}
        }}
        """),
        encoding="utf-8",
    )
    return kt_path


def patch_root_gradle_lint_workaround() -> pathlib.Path | None:
    """Avoid upstream AGP CommentDetector JDK-17 crash (List.removeLast) in
    `:image_picker_android:lintVitalAnalyzeRelease` (ExifDataCopier.java).
    All app lint checks remain enabled."""
    root_kts = pathlib.Path("android/build.gradle.kts")
    if root_kts.exists():
        txt = root_kts.read_text(encoding="utf-8")
        marker = "image_picker_android"
        if marker not in txt:
            block = textwrap.dedent("""\

            // Workaround for upstream AGP CommentDetector JDK-17 NoSuchMethodError
            // (List.removeLast) inside :image_picker_android:lintVitalAnalyzeRelease.
            subprojects {
                if (name == "image_picker_android") {
                    tasks.configureEach {
                        if (name == "lintVitalAnalyzeRelease") {
                            enabled = false
                        }
                    }
                }
            }
            """)
            root_kts.write_text(txt + block, encoding="utf-8")
        return root_kts

    root_groovy = pathlib.Path("android/build.gradle")
    if root_groovy.exists():
        txt = root_groovy.read_text(encoding="utf-8")
        if "image_picker_android" not in txt:
            block = textwrap.dedent("""\

            subprojects {
                if (name == 'image_picker_android') {
                    tasks.configureEach { task ->
                        if (task.name == 'lintVitalAnalyzeRelease') {
                            task.enabled = false
                        }
                    }
                }
            }
            """)
            root_groovy.write_text(txt + block, encoding="utf-8")
        return root_groovy

    return None


def patch_firebase_android() -> list[pathlib.Path]:
    """Copy tracked Firebase client config & wire com.google.gms.google-services."""
    import shutil

    touched: list[pathlib.Path] = []
    src = pathlib.Path("firebase/google-services.json")
    dst = pathlib.Path("android/app/google-services.json")
    if not src.exists():
        return touched
    shutil.copyfile(src, dst)
    touched.append(dst)

    # Declare plugin version in android/settings.gradle.kts
    settings_kts = pathlib.Path("android/settings.gradle.kts")
    if settings_kts.exists():
        s_txt = settings_kts.read_text(encoding="utf-8")
        if "com.google.gms.google-services" not in s_txt:
            s_txt_new, count = re.subn(
                r'(id\("dev\.flutter\.flutter-plugin-loader"\)[^\n]*)',
                r'\1\n    id("com.google.gms.google-services") version "4.4.2" apply false',
                s_txt,
                count=1,
            )
            if count == 0:
                s_txt_new = re.sub(
                    r'(plugins\s*\{)',
                    r'\1\n    id("com.google.gms.google-services") version "4.4.2" apply false',
                    s_txt,
                    count=1,
                )
            settings_kts.write_text(s_txt_new, encoding="utf-8")
            touched.append(settings_kts)

    # Apply plugin in android/app/build.gradle.kts
    app_kts = pathlib.Path("android/app/build.gradle.kts")
    if app_kts.exists():
        a_txt = app_kts.read_text(encoding="utf-8")
        if "com.google.gms.google-services" not in a_txt:
            a_txt_new, count = re.subn(
                r'(id\("dev\.flutter\.flutter-gradle-plugin"\))',
                r'\1\n    id("com.google.gms.google-services")',
                a_txt,
                count=1,
            )
            if count == 0:
                a_txt_new = re.sub(
                    r'(plugins\s*\{)',
                    r'\1\n    id("com.google.gms.google-services")',
                    a_txt,
                    count=1,
                )
            app_kts.write_text(a_txt_new, encoding="utf-8")
            touched.append(app_kts)

    return touched


def main() -> None:
    manifest = patch_manifest()
    xml_files = write_file_paths()
    proguard = write_proguard()
    gradle = patch_gradle()
    firebase_files = patch_firebase_android()
    root_gradle = patch_root_gradle_lint_workaround()
    activity = patch_main_activity()
    print(f"Configured Android successfully: {manifest}, {xml_files}, {proguard}, {gradle}, firebase={firebase_files}, {root_gradle}, {activity}")


if __name__ == "__main__":
    main()

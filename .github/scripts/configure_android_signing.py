#!/usr/bin/env python3
"""Patch the Flutter-generated Android Gradle script to use the release keystore.

Flutter's generated template changes between stable releases (AGP 8 / AGP 9 DSL),
so we patch it instead of replacing it. Only the signing configuration is added.
"""
import pathlib
import sys

if len(sys.argv) != 2:
    raise SystemExit("Usage: configure_android_signing.py <build.gradle.kts>")

path = pathlib.Path(sys.argv[1])
text = path.read_text(encoding="utf-8")

if 'signingConfigs.getByName("release")' in text:
    print("Release signing already present in", path)
    raise SystemExit(0)

if 'signingConfig = signingConfigs.getByName("debug")' not in text:
    print("---- generated build.gradle.kts ----")
    print(text)
    raise SystemExit("Could not find the default debug signingConfig line.")

text = (
    "import java.io.FileInputStream\n"
    "import java.util.Properties\n\n"
    + text
)

android_idx = text.find("\nandroid {")
if android_idx == -1:
    print(text)
    raise SystemExit("Could not find the android { } block.")

properties_block = """

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (!keystorePropertiesFile.exists()) {
    throw GradleException("Missing android/key.properties for release signing.")
}
FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
"""
text = text[:android_idx] + properties_block + text[android_idx:]

build_types_idx = text.find("    buildTypes {")
if build_types_idx == -1:
    print(text)
    raise SystemExit("Could not find the buildTypes block.")

signing_block = """    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storeFile = file(keystoreProperties.getProperty("storeFile"))
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

"""
text = text[:build_types_idx] + signing_block + text[build_types_idx:]
text = text.replace(
    'signingConfig = signingConfigs.getByName("debug")',
    'signingConfig = signingConfigs.getByName("release")',
)

# Enable core library desugaring required by flutter_local_notifications.
import re

if "isCoreLibraryDesugaringEnabled" not in text:
    text = re.sub(
        r"(compileOptions\s*\{\s*\n)",
        r"\1        isCoreLibraryDesugaringEnabled = true\n",
        text,
        count=1,
    )
if "desugar_jdk_libs" not in text:
    text = text.rstrip() + (
        "\n\ndependencies {\n"
        "    coreLibraryDesugaring(\"com.android.tools:desugar_jdk_libs:2.1.4\")\n"
        "}\n"
    )

path.write_text(text, encoding="utf-8")
print("Patched release signing and desugaring into", path)

# Android Build and Installation

## Prerequisites

1. Godot **4.3 or newer** editor binary with matching **Android export templates** installed
   in `~/.local/share/godot/export_templates/<version>.stable/`. The delivered APK used
   Godot 4.7.2 and its `android_release.apk` template.
2. OpenJDK 17+ (`keytool` required for the one-time signing setup).
3. Android SDK with platform-tools, build-tools (`apksigner`) and an Android platform:

   ```bash
   sdkmanager --sdk_root="$ANDROID_HOME" \
     "platform-tools" "build-tools;34.0.0" "platforms;android-34" "cmdline-tools;latest"
   ```

4. The permanent release keystore created once by `tools/setup_signing.sh`.

## One-time signing setup

```bash
./tools/setup_signing.sh
```

This creates `~/.crescent-command-signing/game-release-key.jks` **only if absent**, writes
secret credentials with mode 0600, records fingerprints and produces an AES-256 encrypted
backup in `backup/`. Running it again preserves the existing key. See
[SIGNING.md](SIGNING.md).

## Building a release

```bash
export GODOT_BIN=/path/to/godot
export ANDROID_HOME=$HOME/Android/Sdk
export PATH="$ANDROID_HOME/build-tools/34.0.0:$PATH"
./build-release.sh
```

The script:

1. fails immediately if the keystore, credentials or recorded fingerprint are missing;
2. verifies the keystore certificate still matches the recorded SHA-256;
3. injects credentials into a temporary `game/export_presets.cfg` (restored afterwards);
4. exports the release APK with Godot;
5. validates the archive and verifies the APK signer certificate with `apksigner` or
   `keytool`;
6. copies the result to `builds/release/CrescentCommand.apk` and reports version, size and
   fingerprint.

No password is printed by the build script; Godot's own tool output redacts the signing
arguments.

## Incrementing the version

Edit `android/version.env`:

```
VERSION_CODE=2
VERSION_NAME=1.1.0
```

`VERSION_CODE` must increase for every installable update. `VERSION_NAME` is the human-
readable version also set in `game/project.godot` (`config/version`). Never change the
keystore, alias or package id: `com.seleneworkshop.crescentcommand`.

## Installing on a device

```bash
adb install -r builds/release/CrescentCommand.apk
```

The app is landscape-only, requests no unnecessary permissions, and uses `user://` storage
for settings, saves and progression, so updates preserve player data when signed with the
same key.

Before installing an update, make sure any existing copy of the package was signed with
this release key; a different signing identity must be uninstalled first.

## Verification commands

```bash
apksigner verify --print-certs builds/release/CrescentCommand.apk
apkanalyzer manifest print builds/release/CrescentCommand.apk | grep -i screenOrientation
apkanalyzer manifest application-id builds/release/CrescentCommand.apk
```

Expected: signer SHA-256 `7A181415E2E54E290AAFEB4C5D1C1B1A3C7F1975D16B1699CA320F066373B686`,
application id `com.seleneworkshop.crescentcommand`, `screenOrientation="0"` (landscape).
Declared permissions: `INTERNET` and `REQUEST_INSTALL_PACKAGES` only.

## Environment used for the delivered build

- Host: Debian 13, Linux aarch64, OpenJDK 21.
- Engine: Godot 4.7.2 stable (Linux arm64), Android templates 4.7.2 stable.
- SDK: Android SDK at `~/Android/Sdk` with platforms 34–37 and build-tools 34–36.
- No emulator image or physical device was available, so installation/launch on an Android
  runtime was not exercised. Package structure, manifest and signature were verified.

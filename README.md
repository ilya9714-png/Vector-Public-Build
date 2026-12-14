# PROJECT VECTOR

A portrait, one-touch arcade game built with Godot 4.3. Android first; iOS is a later target after product validation.

## Android debug build

GitHub Actions validates the Godot project and exports an Android debug APK. The APK is an internal testing build, not a store-ready release.

## Build artifact

Open the **Actions** tab, select **Godot validation and Android build**, then download the `project-vector-android-debug` artifact from a successful run.

## Current gameplay systems

- Persistent missions with crystal rewards.
- Cosmetic skin shop with three unlockable player forms.
- Neon PROJECT VECTOR launcher icon.

## Android signing

The CI workflow uses repository Actions secrets `VECTOR_KEYSTORE_BASE64` and `VECTOR_KEYSTORE_PASSWORD` to keep the Android signing identity stable across APK updates.

# Android

AgilaLink runs on Android tablets and phones with Android 9 or newer and a 64-bit ARM processor. Most current devices
qualify.

## Install the app

The Android app is not in the Play Store. Install it from the release:

1. On the device, open the [AgilaLink releases page](https://github.com/Gl33ch3r/agilalink/releases).
2. Download `AgilaLink-android-arm64.apk` from the newest release.
3. Open the downloaded file. Android asks you to allow installs from this source the first time; allow it.
4. Tap **Install**.

The app is called **AgilaLink GCS** and installs beside QGroundControl; it does not replace it.

To update, install the newer APK over the old one. Your settings and plans are kept.

## Connect a vehicle

- **USB telemetry radio**: connect the ground radio with a USB OTG cable or adapter. Android asks whether AgilaLink may
  use the device; allow it, and tick "always" so it is not asked again.
- **Wi-Fi**: join the vehicle's or the ground station's Wi-Fi network. Vehicles sending to port 14550 (UDP) connect
  on their own.
- **Bluetooth**: add a Bluetooth link in Settings → Comm Links.

## Differences from the desktop

- The interface is the same. A tablet gives the best view; on a phone the panels take more of the screen, so fold the
  telemetry stack with the **›** handle when you need the map.
- Pinch to zoom and drag with one finger to move the map.
- Keep the screen on while flying: AgilaLink keeps running in the background, but some Android versions limit apps
  that are not on screen.
- Download [offline maps](planning.md#save-the-map-for-offline-use) before you go into the field.
- USB capture cards may not work on Android; a network video stream is the reliable choice.

## Where files are kept

Plans, logs and videos are saved in the storage folder shown in Settings → General → Storage.

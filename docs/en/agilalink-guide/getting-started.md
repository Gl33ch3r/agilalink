# Getting started

## Install AgilaLink

### Windows

1. Open the [AgilaLink releases page](https://github.com/Gl33ch3r/agilalink/releases).
2. Download `AgilaLink-installer-AMD64.exe` from the newest release.
3. Optional: check the download against the SHA-256 checksum listed in the release notes.
4. Run the installer and follow its steps. AgilaLink GCS appears in the Start menu.

Windows may warn that the app is from an unknown publisher, because the installer is not code-signed. Choose
**More info → Run anyway** if you downloaded it from the releases page above.

### Android

See [Android](android.md#install-the-app). The app needs Android 9 or newer on a 64-bit ARM device.

## First launch

AgilaLink opens on the **Operate** view with a map. With no vehicle connected, a start card offers
to connect one, start the simulator or replay a log; click **Show the map** to close it. Before your first flight, take a few minutes in **Settings** (the gear
at the bottom of the left rail):

1. **Units**: Settings → General → Units. Choose metres or feet, and m/s, km/h, mph or knots for speed.
2. **Map**: Settings → Maps → Map Provider. Satellite imagery helps you see the ground you fly over.
3. **Mapbox token** (optional): Mapbox imagery and 3D terrain need your own free token from
   [mapbox.com](https://www.mapbox.com). Paste it in Settings → Maps → Tokens. It is stored only on your computer.
4. **Flight times**: Settings → Plan View → Battery. Enter how long each of your vehicle types flies on a full battery.
   AgilaLink uses this to tell you whether a mission fits on one battery. See [Planning](planning.md#will-the-battery-last).
5. **Wind limits**: Settings → Operate → Weather. Set the highest wind each vehicle type can handle.

## Connect a vehicle

AgilaLink connects on its own to most vehicles. Plug in or power up, and the vehicle's name appears in the top bar
within a few seconds.

| Connection | What to do |
| --- | --- |
| USB cable to the flight controller | Plug it in. AgilaLink finds it automatically. |
| Telemetry radio (SiK, RFD900 and similar) | Plug the ground radio into USB. AgilaLink finds it automatically. |
| Wi-Fi or a companion computer (UDP) | Most send to port 14550, which AgilaLink listens on by default. |
| TCP or other ports | Settings → Comm Links → Add, choose the type, enter the address and port, then **Connect**. |

When the vehicle connects, AgilaLink downloads its parameters. A progress bar runs along the vehicle pill in the top
bar. Wait for it to finish before you change any settings.

If nothing connects, see [Troubleshooting](troubleshooting.md#the-vehicle-does-not-connect).

## Practise without a vehicle

AgilaLink has a built-in simulator. Click **Train** in the left rail, choose an
airframe, the Albatross UAS or the MQ-9 Reaper, and click **Start Simulated Vehicle**. It takes off, flies missions
and lands like a real aircraft. See [Training with the simulator](simulator.md).

## Where AgilaLink keeps your files

Plans, telemetry logs, videos and photos are saved in the folder set in Settings → General → Storage. On Windows the
default is `Documents\AgilaLink GCS`.

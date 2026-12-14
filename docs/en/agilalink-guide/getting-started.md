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

AgilaLink opens on the **Fly view** with a map. Before your first flight, take a few minutes in **Settings** (the gear
at the bottom of the left rail):

1. **Units**: Settings → General → Units. Choose metres or feet, and m/s, km/h, mph or knots for speed.
2. **Map**: Settings → Maps → Map Provider. Satellite imagery helps you see the ground you fly over.
3. **Mapbox token** (optional): Mapbox imagery and 3D terrain need your own free token from
   [mapbox.com](https://www.mapbox.com). Paste it in Settings → Maps → Tokens. It is stored only on your computer.
4. **Flight times**: Settings → Plan View → Battery. Enter how long each of your vehicle types flies on a full battery.
   AgilaLink uses this to tell you whether a mission fits on one battery. See [Planning](planning.md#will-the-battery-last).
5. **Wind limits**: Settings → Fly View → Weather. Set the highest wind each vehicle type can handle.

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

AgilaLink includes a simulator that connects a simulated vehicle:

1. Open **Settings** > **Simulator**, or press <kbd>Ctrl</kbd>+<kbd>K</kbd>, type `simulator` and press Enter.
2. Choose a vehicle type and click **Start Simulated Vehicle**.
3. Click **Fly** in the left rail.

To fly, choose **APM ArduPlane Vehicle**, leave **Fly the aircraft with a flight model** checked and choose an
**Airframe**:

| Airframe | Takeoff | Cruise | Endurance | Power |
| --- | --- | --- | --- | --- |
| Albatross UAS | Catapult | 68 km/h | 4 h | Battery |
| MQ-9 Reaper | About 700 m of runway | 200 kn | 27 h | Fuel |

The aircraft then flies the way an ArduPlane aircraft does, with the speed, climb and turns of the airframe you chose:

- A takeoff heads north from home, climbs to 50 m and circles.
- Starting a mission takes off and flies the plan, with its loiters, jumps, speed changes and landing. Once it has
  landed and stopped it disarms.
- Going to a location on the map, changing altitude, pausing and returning home work as they do in flight.
- In Manual and FBWA you fly it with a joystick. With no stick input it holds its wings level.
- The battery or fuel runs down as it flies. Fuel shows in the battery indicator as the percentage left.
- The 3D view draws the aircraft as the airframe you chose, with its propeller turning once armed.

In the 3D view, the buttons at the bottom choose where you look from:

- **Free** orbits the scene with the mouse or touch.
- **Chase** follows behind and above the aircraft.
- **FPV** looks out of the aircraft's camera, with a head-up display of the horizon, airspeed, ground speed,
  altitude, climb rate, heading, flight mode and camera angle. The Albatross looks out of its nose camera. The MQ-9
  looks through its sensor ball, which the gimbal controls turn; choosing the MQ-9 turns on **Enable gimbal**.

The other vehicle types connect but stay where they are. To disconnect, click **Stop One Simulated Vehicle**.

## Where AgilaLink keeps your files

Plans, telemetry logs, videos and photos are saved in the folder set in Settings → General → Storage. On Windows the
default is `Documents\AgilaLink GCS`.

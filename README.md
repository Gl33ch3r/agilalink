<p align="center">
  <img src=".github/assets/readme/logo.svg" alt="AgilaLink logo" width="120">
</p>

<h1 align="center">AgilaLink</h1>

<p align="center">
  <b>A ground control station for drones, planes, VTOLs and boats.</b><br>
  Plan, fly and set up any MAVLink vehicle running ArduPilot or PX4.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Qt-6.12-41CD52?logo=qt&logoColor=white" alt="Qt 6.12">
  <img src="https://img.shields.io/badge/C%2B%2B-20-00599C?logo=cplusplus&logoColor=white" alt="C++20">
  <img src="https://img.shields.io/badge/ArduPilot-supported-1f6feb" alt="ArduPilot">
  <img src="https://img.shields.io/badge/PX4-supported-1f6feb" alt="PX4">
  <img src="https://img.shields.io/badge/license-Apache%202.0%20%2F%20GPLv3-8b74ff" alt="License">
</p>

<p align="center">
  <a href="https://github.com/Gl33ch3r/agilalink/releases"><b>Download</b></a> ·
  <a href="docs/en/agilalink-guide/index.md"><b>User guide</b></a> ·
  <a href="#building"><b>Build from source</b></a>
</p>

<p align="center">
  <img src=".github/assets/readme/fly.jpg" alt="Fly view with live weather, attitude, altitude, speed and battery tiles" width="100%">
</p>

AgilaLink is built on [QGroundControl](https://github.com/mavlink/qgroundcontrol) with a redesigned
dark interface: a slim navigation rail, a command search (<kbd>Ctrl</kbd>+<kbd>K</kbd>), and the
flight data laid out as tiles. It keeps everything QGroundControl does and adds tools for setting up
and checking a vehicle before it flies, and a built-in flight simulator for training.

## Download

Get the latest build from the [releases page](https://github.com/Gl33ch3r/agilalink/releases).
Releases are still pre-releases.

| Platform | File |
| --- | --- |
| Windows | `AgilaLink-installer-AMD64.exe` |
| Android (arm64) | `AgilaLink-android-arm64.apk` |
| Debian / Ubuntu (amd64) | `AgilaLink-linux-amd64.deb`, installed with `sudo apt install ./AgilaLink-linux-amd64.deb` |
| User guide | `AgilaLink-GCS-User-Guide.pdf` |

Each file has a `.sha256` file to check it against.

## Highlights

### Set up any airframe

Pick what you're building from pictures, and AgilaLink writes the frame and output parameters for you.

<p align="center">
  <img src=".github/assets/readme/frame.jpg" alt="Frame page listing fixed-wing, VTOL and copter types" width="100%">
</p>

- **ArduPilot frames:** six fixed-wing types (conventional, V-tail, delta, twin boom, twin motor,
  glider), twelve VTOL types (quadplanes, tiltrotors and tailsitters), all copter frames,
  helicopters and boats.
- **Wiring included:** control surfaces, motors and tilt servos are assigned to outputs, and the
  vehicle is rebooted once it has confirmed every parameter. If it rejects one, nothing is rebooted.
- **PX4 airframes** use the same frame pictures.

### Know before you fly

- **Preflight checklists** for each vehicle type, including boats. Add your own checks, and
  override when you need to.
- **Weather check** from [Open-Meteo](https://open-meteo.com): wind, gusts, rain and thunderstorms
  at the vehicle, compared with a wind limit you set for each vehicle type.
- **Setup overview** showing what's done and the current settings at a glance.

<p align="center">
  <img src=".github/assets/readme/setup.jpg" alt="Vehicle setup overview with required steps and current settings" width="100%">
</p>

### See it in 3D

- Satellite imagery draped over real terrain relief.
- Buildings downloaded from OpenStreetMap around the vehicle, with a warning when a mission leg
  passes through or too close above one.
- The mission path and the track already flown, drawn in the scene.

### Train with the simulator

Fly a simulated aircraft without a vehicle, a radio or any risk. It is built into the Windows, Android
and Linux apps: open **Settings → Simulator**, choose an airframe and click **Start Simulated Vehicle**.

<p align="center">
  <img src=".github/assets/readme/simulator.png" alt="The simulator's Albatross UAS and MQ-9 Reaper models" width="100%">
</p>

- **Two aircraft:** the **Albatross UAS**, a 3 m electric survey plane launched from a catapult, and
  the **MQ-9 Reaper**, a 20 m long-endurance aircraft that takes off from a runway and burns fuel.
- **Flies like ArduPlane:** takeoff, missions with loiters, jumps and speed changes, Go to location,
  Return and landing, and Manual or FBWA with a joystick.
- **Chase and FPV cameras** in the 3D view. FPV looks out of the aircraft's camera with a head-up
  display; the MQ-9's sensor ball turns with the gimbal controls.
- **Up to 20× real time,** to watch a long mission or an MQ-9 endurance flight.

See [Training with the simulator](docs/en/agilalink-guide/simulator.md).

### Plan and review

- Mission, fence and rally planning in a single side panel.
- **Log replay with video:** replay a telemetry log and the recording from that flight plays
  alongside it, in sync.

<p align="center">
  <img src=".github/assets/readme/plan.jpg" alt="Plan view with the mission panel" width="100%">
</p>

### Plus everything from QGroundControl

Survey and structure-scan missions, sensor and radio calibration, parameter editing,
GStreamer video, multiple vehicles at once, the MAVLink Inspector and onboard log download.

## User guide

The [AgilaLink GCS user guide](docs/en/agilalink-guide/index.md) covers installing, vehicle setup,
planning, flying, after the flight, boats, Android, the simulator, every setting, troubleshooting
and safety. Each release also includes it as a PDF.

## Building

AgilaLink builds like QGroundControl. You need **Qt 6.12** and **CMake**. On Windows, you also need
**Visual Studio 2022 Build Tools**.

```bash
just configure   # configure build/ with the default preset
just build       # build it
just test        # run the unit and integration tests
```

Without `just`, run `cmake --preset default` and then `cmake --build build --config Debug`.
The simulator is included in every build type; configure with `-DQGC_ENABLE_SIMULATOR=OFF` to leave
it out of a Release build.
See [tools/README.md](tools/README.md) for every recipe and
[the QGroundControl build guide](https://docs.qgroundcontrol.com/master/en/qgc-dev-guide/getting_started/)
for setting up Qt on each platform.

### Map tokens

The Mapbox imagery and terrain need your own Mapbox token. Enter it in
**Settings → Maps → Tokens**. It is saved in your local settings file and is never part of the source.

## Contributing

Read [AGENTS.md](AGENTS.md) for the build, test and lint commands, and
[CODING_STYLE.md](CODING_STYLE.md) for the conventions. Contributions must be compatible with both
licenses below.

## License and credits

AgilaLink is a fork of [QGroundControl](https://github.com/mavlink/qgroundcontrol) by the
Dronecode Project and its contributors. Like QGroundControl, it is dual-licensed under
[Apache 2.0](LICENSE-APACHE) and [GPL v3](LICENSE-GPL); see [COPYING](.github/COPYING.md).
Weather data comes from [Open-Meteo](https://open-meteo.com), and building data is
© [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors.

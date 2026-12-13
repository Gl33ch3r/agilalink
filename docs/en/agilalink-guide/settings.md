# Settings reference

This chapter lists the settings AgilaLink adds to QGroundControl, with their defaults. Open **Settings** with the gear
at the bottom of the left rail, or press <kbd>Ctrl</kbd>+<kbd>K</kbd> and type the setting's name.

## Fly View → Weather

| Setting | Default | What it does |
| --- | --- | --- |
| Weather check before arming | On | Checks the wind, gusts and rain at the vehicle, and shows the 12-hour forecast. Needs an internet connection. |
| Wind limit: multirotors | 10 m/s | Highest wind for multirotors. Gusts may be up to 1.5 times this. |
| Wind limit: fixed wing | 12 m/s | The same for fixed wing |
| Wind limit: VTOL | 9 m/s | The same for VTOL |
| Wind limit: rovers | 15 m/s | The same for rovers |
| Wind limit: boats | 8 m/s | The same for boats |
| Wind limit: other vehicles | 10 m/s | The same for any other vehicle |

## Fly View → General

| Setting | Default | What it does |
| --- | --- | --- |
| Use Preflight Checklist | Off | Shows the preflight checklist for the vehicle type in the vehicle pill |
| Enforce Preflight Checklist | Off | The vehicle cannot be armed until the checklist is complete |
| Show Telemetry Log Replay Status Bar | Off | Shows the replay bar for [log replay with video](after-flight.md#replay-a-flight-with-its-video) |

## Plan View → Airports

| Setting | Default | What it does |
| --- | --- | --- |
| Airport no-fly zones | On | Shows airports from OpenStreetMap on the maps and warns when a mission comes too close |
| Distance from airports | 10 km | The distance kept from every airport (0.5 to 20 km). Check the rules where you fly. |

## Plan View → Battery

| Setting | Default | What it does |
| --- | --- | --- |
| Flight time: multirotors | 20 min | Flight time on a full battery, used by the battery checks |
| Flight time: fixed wing | 60 min | The same for fixed wing |
| Flight time: VTOL | 45 min | The same for VTOL |
| Flight time: rovers | 60 min | The same for rovers |
| Flight time: boats | 60 min | The same for boats |
| Flight time: other vehicles | 20 min | The same for any other vehicle |
| Announce battery remaining percent | 30% | The low-battery announcement level, and the reserve the battery checks keep for landing |

## Maps

| Setting | Where | What it does |
| --- | --- | --- |
| Map provider and type | Maps → Map Provider | The imagery shown on the maps |
| 3D terrain | Maps → 3D Terrain | Terrain relief in the 3D map and the 3D view |
| Show OpenSeaMap sea marks | Maps → Sea Charts | Buoys, beacons and harbour marks over the imagery |
| Offline maps | Maps → Offline Maps | Download, delete, import and export map areas |
| Tokens | Maps → Tokens | Your Mapbox and other map provider keys, kept only on this computer |

## Updates

AgilaLink checks the [releases page](https://github.com/Gl33ch3r/agilalink/releases) for a newer full release when it
starts. When there is one, a blue dot appears on the logo at the top of the rail, and the tool menu offers the
download. Pre-releases (alpha, beta) are not announced.

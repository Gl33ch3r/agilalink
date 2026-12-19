# AgilaLink GCS user guide

AgilaLink GCS is a ground control station for drones, planes, VTOLs and boats running ArduPilot or PX4. It is built
on QGroundControl and adds a redesigned interface and tools for checking a flight before it starts.

This guide shows how to install AgilaLink, set up a vehicle, plan a mission, fly it and review it afterwards. Each
chapter stands on its own, so you can go straight to the task you need.

## Contents

1. [Getting started](getting-started.md): install the app, first launch, connect a vehicle
2. [Finding your way around](interface.md): the rail, the top bar, command search and the views
3. [Setting up a vehicle](setup.md): frame, sensors, radio, flight modes, battery and failsafes
4. [Planning a mission](planning.md): waypoints, surveys, fences, and AgilaLink's flight checks
5. [Flying](flying.md): the Operate view, the pre-flight card, takeoff, the instrument dock and emergencies
6. [After the flight](after-flight.md): logs, replay with video, flight time history
7. [Boats](boats.md): setting up and running a surface vessel
8. [Android](android.md): using AgilaLink on a tablet or phone
9. [Training with the simulator](simulator.md): fly a simulated Albatross UAS or MQ-9 Reaper, with FPV
10. [Settings reference](settings.md): every AgilaLink setting, with its default
11. [Troubleshooting](troubleshooting.md): common problems, keyboard shortcuts and a glossary
12. [Safety and the rules](safety.md): what the checks can and cannot tell you

## What AgilaLink adds to QGroundControl

| Feature | Where | Chapter |
| --- | --- | --- |
| Full-screen map with an instrument dock | Operate view | [Flying](flying.md) |
| Pre-flight card: weather, GPS, battery, airports | Operate view | [Flying](flying.md#before-you-arm) |
| Return-home alert | Operate view, once armed | [Flying](flying.md#return-home-alert) |
| Airport no-fly zones | Plan and Fly maps | [Planning](planning.md#airport-no-fly-zones) |
| "Will the battery last?" with wind | Plan view | [Planning](planning.md#will-the-battery-last) |
| Best time to fly (12-hour forecast) | Plan view, Operate view | [Planning](planning.md#best-time-to-fly) |
| Flight time learned from your flights | Plan view | [After the flight](after-flight.md#flight-time-history) |
| Save the map for offline use | Plan view | [Planning](planning.md#save-the-map-for-offline-use) |
| Frame chooser with pictures | Vehicle setup | [Setup](setup.md#frame) |
| Preflight checklist per vehicle type, with your own checks | Operate view | [Flying](flying.md#preflight-checklist) |
| Log replay with the flight video | Operate view | [After the flight](after-flight.md#replay-a-flight-with-its-video) |
| Boat support and sea charts | Setup, Plan, Fly | [Boats](boats.md) |
| Android app | – | [Android](android.md) |
| Flight simulator: Albatross UAS and MQ-9 Reaper, chase and FPV views | Settings, 3D view | [Training with the simulator](simulator.md) |

::: warning
AgilaLink helps you decide whether a flight is safe; it does not decide for you. The weather, battery and airport checks
are estimates. Always follow the rules where you fly and use your own judgement. See [Safety and the rules](safety.md).
:::

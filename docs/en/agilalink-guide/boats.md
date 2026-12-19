# Boats

AgilaLink supports surface vessels (USVs) running ArduPilot Rover with the boat frame, and PX4 boats. Both report
themselves as boats, and AgilaLink adapts its views to them.

## Set up a boat

### ArduPilot

1. Load ArduPilot Rover on the flight controller.
2. In Vehicle setup, open the **Frame** page and choose **Boat**, or set `FRAME_CLASS` to 2.
3. The **Boat** page then appears in Vehicle setup. Work through its sections:
   - **Hull and steering**: how the boat steers: two motors steered by their difference (skid steering), a motor
     turned by the steering servo (vectored thrust), or a motor and rudder.
   - **Navigation**: how it follows the route between waypoints.
   - **Pivot turns**: whether a skid-steered boat may turn on the spot at sharp corners.
   - **Holding position**: what it does when it reaches a waypoint or is told to hold.
   - **Failsafes**: what it does when the radio or the ground station link is lost.
4. Set up the radio, flight modes and failsafes as for any vehicle. See [Setting up a vehicle](setup.md).

### PX4

Choose a boat airframe on the **Airframe** page.

## What changes for a boat

- **Map**: the boat shows as a hull, not an aircraft arrow.
- **Operate view**: the instrument dock shows speed in knots, heading, course over ground and throttle instead of
  the attitude, altitude and climb.
- **Actions**: there is no Takeoff or Land. Start a mission or switch modes instead.
- **Plan**: boat waypoints have no altitude.
- **Checklist and wind**: boats have their own preflight checklist, wind limit (8 m/s by default) and flight time.

## Sea charts

Turn on Settings → Maps → Sea Charts → **Show OpenSeaMap sea marks** to draw buoys, beacons, lights and harbour marks
from [OpenSeaMap](https://www.openseamap.org) over the map imagery.

::: warning
OpenSeaMap is a community chart, not an official nautical chart. It does not show depth. Check official charts and
local notices before running a boat in unfamiliar water.
:::

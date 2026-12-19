# After the flight

## Telemetry logs

AgilaLink records every connection to a telemetry log (`.tlog`) in the `Telemetry` folder of your storage folder
(Settings → General → Storage). It holds everything the vehicle sent: position, attitude, battery and messages.

## Download the vehicle's logs

The flight controller keeps its own, more detailed logs. To copy them to your computer:

1. Open **Analyze** from the left rail.
2. Choose **Log Download**.
3. Click **Refresh**, tick the logs you want and click **Download**.

ArduPilot logs (`.bin`) and PX4 logs (`.ulg`) open in tools such as Mission Planner, UAV Log Viewer, PX4 Flight Review
or PlotJuggler.

## Replay a flight with its video

AgilaLink can replay a telemetry log and play the video recorded on the same flight beside it, in sync.

1. Disconnect every vehicle. A log cannot be replayed while a vehicle is connected.
2. Turn on Settings → Operate → **Show Telemetry Log Replay Status Bar**. A replay bar appears along the bottom of the
   window.
3. Click **Load Telemetry Log** and choose the flight's `.tlog`.
4. Click **Load Video** and choose its recording (`.mkv`, `.mov` or `.mp4`).
5. Click **Play**. The vehicle flies the map again while the video plays in a panel beside it.

If the video and the telemetry are out of step, use the **−1 s** and **+1 s** buttons on the video panel until they
match; **Reset** sets the offset back to zero. Dragging the replay slider moves both together.

## Flight time history

AgilaLink records each flight of the connected vehicle, from arming to disarming: how long it flew and how much of the
battery it used. From flights of at least 3 minutes that used at least 10% of the battery, it works out the flight
time on a full battery for that vehicle type.

The Plan view shows what it has learned, for example:

> Your last 5 flights show 23 min on a full battery

- Click **Use** to copy it into the flight time setting, so the [battery checks](planning.md#will-the-battery-last)
  use your real figure.
- **Battery wear**: once there are 10 flights, AgilaLink compares your latest 5 flights with your first 5. If the
  latest ones are 10% or more shorter, it tells you the batteries may be wearing out.

The history keeps the last 30 flights for each vehicle type. Only the vehicle that is active in the Operate view is
recorded.

## Flights

**Analyze** > **Flights** lists every flight flown from this ground station, newest first: from arming to disarming,
with its date, flight time, distance and the battery it used. Above the list are this month's flight time and
distance.

Click a flight to see its track, drawn north up from the green start to the violet end, and its highest altitude.
**Remove** forgets the flight. AgilaLink keeps the last 100 flights; a flight shorter than 10 seconds is not kept.

## Other tools in Analyze

- **MAVLink Inspector**: every message the vehicle sends, with live values and charts.
- **MAVLink Console**: the flight controller's text console (PX4 and some ArduPilot boards).
- **Vibration**, **GeoTag images** and other tools, depending on the firmware.

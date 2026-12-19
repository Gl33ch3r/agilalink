# Flying

## The Operate view

The map fills the window. Everything else floats over it as glass panels:

| Where | What |
| --- | --- |
| Left | The rail with the views |
| Top | The top bar: vehicle, command search and status pills |
| Right | The **context stack**: pre-flight checks before arming; the battery, return home and the next waypoint once armed |
| Beside the stack | The compass and the map controls (2D/3D, zoom, centre on the vehicle) |
| Bottom centre | The **instrument dock**, and above it the **action bar**: Takeoff, Pause, Land, Return and other actions |
| Bottom left | The video, when a camera stream is set up |

The **instrument dock** shows what you read most, in one bar along the bottom:

| Vehicle | Instruments |
| --- | --- |
| Aircraft | Attitude ball, airspeed (and ground speed), altitude above home (and above sea level), climb rate, heading |
| Boat | Speed in knots, heading and course over ground, throttle |
| Both | Battery: a ring of what is left, the voltage and the time left |

The **›** handle beside the stack folds it into a slim card of four values: altitude, speed, battery and time to home.
Click **‹** to open it again. AgilaLink remembers your choice.

The map shows the vehicle, the mission, the geofence, rally points and [airport zones](planning.md#airport-no-fly-zones).
Drag to move the map, scroll or pinch to zoom, and right-drag to turn and tilt it in 3D.

## Before you arm

Before arming, the stack shows the **Pre-flight** card. Each check gets a green tick or an amber mark:

| Check | Green when |
| --- | --- |
| **Weather** | Wind, gusts and rain at the vehicle are within your limits ([weather check](#weather-check)) |
| **GPS** | The GPS has at least a 3D fix; the number of satellites and the fix type are shown |
| **Battery** | The charge is above your low-battery reserve; the voltage is shown |
| **Battery lasts** | With a mission loaded: it fits on the battery, in the current wind |
| **Airport** | The nearest airport is farther than the distance you keep from airports |

The header counts them: *5 of 5 ready*. An amber mark does not stop you from arming; it tells you what to look at.

Below it, the **Mission** card shows the mission's distance and its time in the wind, and the
[12-hour forecast](planning.md#best-time-to-fly). Without a mission it shows only the forecast, as **Weather ahead**.
The forecast is for the place at the center of the map: pan the map to see the weather somewhere else, and the card
updates a moment after the map stops moving.

### Weather check

AgilaLink fetches the current weather at the vehicle from [Open-Meteo](https://open-meteo.com) every 10 minutes, and
again when the vehicle moves more than 2 km. It passes when:

- the wind is at or below your limit for the vehicle type,
- gusts are at or below one and a half times that limit,
- there is no rain and no thunderstorm.

Set the limits in Settings → Operate → Weather. The defaults are 10 m/s for multirotors, 12 m/s for fixed wing,
9 m/s for VTOL, 15 m/s for rovers, 8 m/s for boats and 10 m/s for other vehicles. Turning off **Weather check before
arming** also turns off the forecast.

### Preflight checklist

Turn on Settings → Operate → **Use Preflight Checklist** to get a checklist made for each vehicle type, including
boats. Open it from the vehicle pill in the top bar.

- Tick each item as you check it. Items that AgilaLink can check itself, such as the battery, GPS, sensors and
  weather, are ticked when they pass.
- **Your checks**: add your own items, such as "Propellers tight" or "Payload secured". They come last in the
  checklist of that vehicle type.
- **Override**: when you have checked something another way, you can override the checklist. It stays overridden
  until you reset it.

With **Enforce Preflight Checklist** on, the vehicle cannot be armed until the checklist is complete.

## Take off

1. Check the Pre-flight card and the area around the vehicle.
2. Click **Takeoff** in the action bar.
3. Set the takeoff altitude with the slider on the right edge.
4. Drag the confirm slider at the top of the map to the right.

To fly a mission, upload it in the Plan view first. Then start it from the dock once the vehicle is ready.

## In flight

Once armed, the stack shows:

1. **Battery**: charge and voltage, a charge bar, and the **return-home** line (see below).
2. **Flight**: altitude above home, ground speed, climb rate and distance from home. The header shows pitch and roll.
   Boats see heading, speed in knots and course instead.
3. **Waypoint**: during a mission, the current waypoint, its distance and time away, progress through the mission and
   the wind.

The action bar changes to the flight actions:

| Action | What it does |
| --- | --- |
| **Pause** | Stops and holds position |
| **Land** | Lands where the vehicle is |
| **Return** (red) | Flies home, or to the nearest rally point, and lands |
| **Actions** | More guided actions and your MAVLink actions |

Every action asks you to confirm with the slider at the top of the map, so a stray click does nothing.

### Guided actions on the map

Click the map while flying to send the vehicle somewhere: **Go to location**, **Orbit** around a point, point the
camera with **ROI**, or move home.

### Return-home alert

Once armed, the return-home line in the Battery card compares two times:

- **the time to fly home**: the distance home at the vehicle's cruise or hover speed, corrected for the wind (as
  measured by the vehicle, or else the forecast), plus the time to come down for multirotors and VTOLs;
- **the battery time left** before the reserve: from the battery's own estimate when it reports one, otherwise from
  your flight time setting.

For example: *Return home 2:10 · 6:05 spare*. The line turns:

- **amber, "Return home soon"**, when less than 2 minutes are spare, or less than half the time home on long flights;
- **red, "Return home now"**, when less than 30 seconds are spare, or when the wind is too strong to make it home.

Each level is also **spoken once** per flight. When you hear "Return home now", return straight away.

## Video

With a camera stream set up in Settings → Video, the video shows in the corner of the Operate view.

- **Swap**: click the small window to swap the map and the video.
- **Resize** the small window by dragging its corner, or hide it with its button.
- **Video sources**: with several cameras, a button above the small window switches source and arranges their tiles.
- **Full screen**: use the video's full-screen button to show the video alone.
- **Capture cards**: a USB HDMI capture card shows up as a video source. If it has no signal, AgilaLink tells you
  instead of showing a frozen picture.

Recording and photos are controlled from the camera panel when the vehicle has a MAVLink camera.

## 3D view

**3D View** in the action bar shows the vehicle, the mission and the track flown over real terrain, with satellite
imagery and buildings from OpenStreetMap. It warns when a leg of the mission passes through, or too close over, a
building. The switch at its top left goes back to the **Map**, or chooses whether you orbit the scene (**3D**), follow
the vehicle (**Chase**) or look out of its camera (**FPV**); see [Training with the
simulator](simulator.md#the-3d-view).

## When something goes wrong

| Situation | What to do |
| --- | --- |
| **"Return home now"**, or the battery is critical | Press **Return**. If the vehicle is close, **Land** may be quicker. |
| **The telemetry link drops** | The vehicle follows its link-loss failsafe, usually Return. Keep the radio transmitter ready; it still controls the vehicle. |
| **The vehicle drifts or the GPS is lost** | Switch to a mode that does not need GPS on your transmitter, and fly it back by hand. |
| **The vehicle does not arm** | Read the reason in the vehicle pill's messages. See [Troubleshooting](troubleshooting.md#the-vehicle-does-not-arm). |
| **Strong wind** | Fly into the wind on the way out, so the way home is downwind. |

::: tip
Know your transmitter's Return switch. It works even when AgilaLink, or the link to it, does not.
:::

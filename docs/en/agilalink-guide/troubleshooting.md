# Troubleshooting

## The vehicle does not connect

- **USB**: try another cable (many charge-only cables carry no data) and another USB port. Wait 10–20 seconds; some
  flight controllers start slowly.
- **Telemetry radio**: check that both radios are powered and paired. They show a solid link light when connected.
- **Another program has the port**: close Mission Planner, other copies of AgilaLink or QGroundControl, and anything else
  that may use the serial port.
- **Wi-Fi/UDP**: check that the computer is on the vehicle's network and that a firewall is not blocking AgilaLink.
- **Settings → Comm Links**: check that **AutoConnect** is on for the link type, or add the link by hand.

## The vehicle does not arm

Open the vehicle pill in the top bar and read the latest messages; the flight controller says why it refused. Common
reasons:

| Message mentions | Fix |
| --- | --- |
| Compass, accelerometer or calibration | Calibrate the sensors in [Vehicle setup](setup.md#sensors) |
| GPS, fix or HDOP | Wait in the open for more satellites |
| Battery | Charge or replace the battery, or check the battery setup |
| RC, throttle | Check the transmitter is on and the throttle is low |
| Safety switch | Press the safety switch on the GPS module |
| Checklist | Complete the [preflight checklist](flying.md#preflight-checklist) |

## The weather or the forecast shows "no data"

The weather comes from Open-Meteo over the internet. Check the connection. AgilaLink tries again every minute, and keeps
the last weather for up to 30 minutes while it is offline.

## The airport check shows "no data" or "checking…"

The airports are downloaded from OpenStreetMap the first time an area is shown. Check the internet connection;
AgilaLink tries again every minute. Once downloaded, an area's airports are kept on your computer for 30 days and show
without a connection.

## The battery check says "not enough battery" but the vehicle flies longer

Set the real flight time of your vehicle type in Settings → Plan View → Battery, or click **Use** on the learned flight
time in the Plan view. Check also the reserve (Announce battery remaining percent).

## The map is blank or blurry in the field

The map needs an internet connection unless you saved it for offline use first. See
[Save the map for offline use](planning.md#save-the-map-for-offline-use).

## There is no video

- Check the video source and address in Settings → Video.
- For a USB capture card, check that it shows up as a video source and that the camera is sending a signal.
- On Windows, allow AgilaLink through the firewall for network video streams.

## Keyboard shortcuts

| Keys | Action |
| --- | --- |
| <kbd>Ctrl</kbd>+<kbd>K</kbd> | Command search |
| <kbd>Esc</kbd> | Close the open panel or dialog |
| Scroll wheel | Zoom the map |
| Right-drag | Turn and tilt the map in 3D |

## Glossary

| Term | Meaning |
| --- | --- |
| **Arm** | Enable the motors, so the vehicle can fly. Disarm to make it safe. |
| **Failsafe** | What the vehicle does on its own when something fails, such as a lost link or a low battery |
| **Geofence** | An area the vehicle must stay inside or keep out of |
| **GPS fix** | How well the GPS knows the position: 3D is the minimum for flying, RTK is centimetre-accurate |
| **Home** | Where the vehicle took off, and where Return brings it back |
| **MAVLink** | The protocol the vehicle and AgilaLink use to talk to each other |
| **Rally point** | A safe landing spot used by Return instead of home |
| **Reserve** | The battery kept for landing, not counted as flight time |
| **RTL / Return** | Return to launch: the vehicle flies home and lands |
| **USV** | Uncrewed surface vessel: a boat |
| **VTOL** | An aircraft that takes off vertically and flies like a plane |

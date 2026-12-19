# Training with the simulator

AgilaLink can fly a simulated aircraft, so you can practise planning, flying and emergencies without a vehicle, a
radio or any risk. The simulator is built into AgilaLink on Windows, Linux and Android; there is nothing else to
install.

Two aircraft fly: the **Albatross UAS**, a small electric survey plane, and the **MQ-9 Reaper**, a large
long-endurance aircraft. Each takes off, climbs, turns and lands with its own performance, and the 3D view shows it
from the outside or through its own camera.

## Start a simulated aircraft

1. Click **Train** in the left rail.
2. Click the card of the aircraft to fly.
3. Choose where it starts, the **Speed**, and whether it has a camera, a gimbal and ADS-B traffic.
4. Click **Start simulated flight**. AgilaLink switches to the **Operate** view.

**Settings** > **Simulator** has the same settings and a few more for testing, such as fresh firmware parameters
and a served video stream.

| Setting | What it does |
| --- | --- |
| Aircraft card | The aircraft to fly. See [The aircraft](#the-aircraft). |
| **Start at** | Where the aircraft starts. It takes off heading north from there. |
| **Speed** | How many times faster than real time it flies: 1×, 2×, 5×, 10× or 20×. Use a higher speed to watch a long mission or an MQ-9 endurance flight. |
| **Camera** | Gives the aircraft a camera you can take photos and video with. |
| **Gimbal** | Gives the aircraft a gimbal, so its camera can be pointed. Choosing the MQ-9 turns it on. |
| **ADS-B traffic** | Adds simulated traffic around home. |

Each click of **Start simulated flight** adds another aircraft. **Stop one simulated vehicle** disconnects one.

Under **Other vehicles**, the buttons start a copter, rover, boat or sub. They connect so you can try their setup and
planning screens, but they do not move.

## The aircraft

| | Albatross UAS | MQ-9 Reaper |
| --- | --- | --- |
| Wingspan | 3 m | 20 m |
| Takeoff | Catapult: flying the moment it launches | Runway: about 700 m of take-off roll |
| Cruise | 68 km/h | 200 kn |
| Top speed | 129 km/h | 240 kn |
| Ceiling | About 4,000 m | 15,240 m (50,000 ft) |
| Bank limit | 45° | 30° |
| Endurance | 4 h on its battery | 27 h on its fuel |
| Camera | Fixed in the nose, looking a little down | Sensor ball under the chin, on a gimbal |

The figures come from the makers' and operators' published data. Neither aircraft has a published stall speed, so
the stall speeds, climb rates and roll rates are estimates.

A fast aircraft needs room: unless you set a radius, the MQ-9 circles about 5.5 km across and the Albatross about
110 m. Plan the MQ-9's waypoints several kilometres apart.

## Flying it

The simulated aircraft behaves like an ArduPlane aircraft. Use the same actions you would in the field:

| You do | The aircraft |
| --- | --- |
| **Takeoff** in the action bar | Launches or rolls, climbs to 50 m and circles where it got there |
| **Start Mission** | Takes off if it is on the ground and flies the plan. It flies waypoints, loiters (for ever, for turns, for a time or to an altitude), jumps and speed changes, then lands on the landing item, stops and disarms. A mission without a landing ends by flying home and circling |
| Click the map and **Go to location** | Flies there and circles it |
| **Change Altitude** | Climbs or descends to the new altitude, still circling |
| **Pause** | Circles where it is |
| **Return** | Flies home at 100 m, or higher if it is already higher, and circles |
| Change to **Manual** or **FBWA** | Follows your joystick or the virtual joystick. Let go of the sticks and it holds its wings level at cruise speed |

The battery or fuel runs down as it flies, faster at full throttle and in climbs. The battery indicator shows the
percentage left and the time left. When it runs out, the engine stops and the aircraft glides down.

Mistakes are safe here, so try the emergencies: return home from far away, change mode in the middle of a mission,
or let the battery run low and watch the warnings.

## The 3D view

Click **3D View** in the action bar to see the aircraft as a model: the Albatross with its twin tail booms, or the
MQ-9 with its long wing and V-tail. The propeller turns once the aircraft is armed. If there is no **3D View**
button, turn it on in **Settings** > **3D View**.

The switch at the top left of the 3D view chooses where you look from:

| Button | View |
| --- | --- |
| **Map** | Back to the map |
| **3D** | Orbit the scene with the mouse or touch, as for any vehicle |
| **Chase** | Behind and above the aircraft, turning with it |
| **FPV** | Out of the aircraft's camera, with a head-up display |

In **FPV** the head-up display shows the horizon and a pitch ladder, an airspeed tape on the left with the ground
speed (**GS**) under it, an altitude tape on the right with the climb rate (**V/S**) under it, a heading tape across
the top, the flight mode, where the camera points (**CAM**) and the distance home. The Albatross looks out of its nose camera, which banks and climbs with the
aircraft. The MQ-9 looks through its sensor ball, which stays level as the aircraft banks; point it with the gimbal
controls as you would a real gimbal.

## What the simulator leaves out

- The ground is flat at the height of home. Hills and buildings are drawn in the 3D view when map data is loaded, but
  the aircraft does not collide with them.
- The air is calm: there is no wind or turbulence.
- The aircraft does not stall, spin or break. Sensors, radio links and motors do not fail.
- It flies like ArduPlane, not like PX4.

Practise with the simulator, then fly the real aircraft with an instructor and the checks in
[Safety and the rules](safety.md).

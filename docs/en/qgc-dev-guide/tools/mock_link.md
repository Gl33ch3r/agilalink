# Mock Link

_Mock Link_ allows you to create and stop links to multiple simulated (mock) vehicles. Debug builds always include it;
release builds include it unless configured with `-DQGC_ENABLE_SIMULATOR=OFF`.

Apart from ArduPlane (below) the simulated vehicles do not fly, but they allow easy testing of:

- Mission upload/download
- Viewing and changing parameters
- Testing most setup pages
- Multiple vehicle UIs

It is particularly useful for unit testing error cases for mission upload/download.

## Using Mock Link

To use _Mock Link_:

1. Access _Mock Link_ by selecting the _Application Settings_ icon in the top toolbar and then **Simulator** in the sidebar.
1. Choose the **Vehicle Type** (PX4, ArduPilot Copter/Plane/Sub/Rover, or Generic) and **Home Location**, and optionally a served video stream and simulated camera, gimbal, proximity sensors or ADS-B vehicles.
1. Click **Start Simulated Vehicle** to create a vehicle link with those settings.

   - Each time you click the button a new connection will be created.
   - When there is more than one connection the multiple-vehicle UI will appear.

1. Click **Stop One Simulated Vehicle** to stop the currently active vehicle.

Using _Mock Link_ is then more or less the same as using any other vehicle.

## Flight model

An ArduPlane vehicle started with **Fly the aircraft with a flight model** checked (the `simulateFlight` configuration
property, or `MockConfiguration::OptionSimulateFlight` in tests) is flown by a point-mass fixed-wing model
(`SimFlightModel`). `MockLinkFlightSim` gives it ArduPlane's behaviour: its flight modes, guided go-to and altitude
change, `MANUAL_CONTROL` stick input, and missions with takeoff, waypoints, loiters, `DO_JUMP`, `DO_CHANGE_SPEED`
and landing. The vehicle reports its position, attitude, `VFR_HUD`, `MISSION_CURRENT` and `MISSION_ITEM_REACHED`
from the model. The ground is flat at the home altitude.

The airframes come from `src/Comms/MockLink/SimAirframes.json`, chosen with the `simulatedAirframe` property. Each
gives its speeds (m/s), climb and sink rates, bank limit, roll rate, takeoff acceleration, ceiling (m AMSL), glide
ratio and endurance at cruise, whether it takes off from a runway or a catapult, and whether it carries a battery
(capacity in mAh) or fuel (capacity in mL). Add an airframe by adding an entry; one with impossible performance is
skipped with a warning.

The 3D view draws a simulated aircraft as its airframe (`src/Viewer3D/Viewer3DQml/Aircraft`), built from Qt Quick 3D's
built-in shapes at true size. Other fixed-wing vehicles are drawn as the Albatross and multirotors as the F450.
`Viewer3DVehicleModel` also carries the vehicle's cameras for the 3D view's Chase and FPV modes: the FPV camera is
fixed to the body, or held against the horizon by the active gimbal when there is one.

::: tip
To test with a vehicle that flies, use a SITL simulator. [`tools/simulation`](https://github.com/mavlink/qgroundcontrol/tree/master/tools/simulation) in the source tree has a lightweight MAVLink vehicle simulator and an ArduCopter SITL launcher.
:::

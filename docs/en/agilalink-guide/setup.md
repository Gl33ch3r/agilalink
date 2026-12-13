# Setting up a vehicle

Open **Vehicle setup** from the left rail with the vehicle connected. The overview at the top shows which steps are
done and which still need attention. Work through them in the order listed; a vehicle is ready to fly when every
required step shows as done.

::: tip
Remove the propellers before any setup step that can spin the motors, such as motor tests and output checks.
:::

## Frame

Choose what you are building from pictures, and AgilaLink sets the frame and output parameters for you.

### ArduPilot

The **Frame** page groups the vehicle types:

- **Planes**: conventional, V-tail, delta wing, twin boom, twin motor and glider.
- **VTOL**: quadplanes (including hexa, octa and Y6 layouts), tiltrotors and tailsitters.
- **Copters**: every ArduCopter frame, including quad, hexa, octa, Y6 and helicopters.
- **Boats**: see [Boats](boats.md).

1. Click the picture that matches your vehicle.
2. Check the output assignment shown with it: which servo output drives which motor or control surface.
3. Click **Apply & reboot**.

AgilaLink writes the parameters and waits until the vehicle confirms every one of them before it reboots the vehicle.
If the vehicle rejects a parameter, nothing is rebooted and you are told which step failed.

**VTOL:** a quadplane needs VTOL support switched on first (`Q_ENABLE`), which only takes effect after a reboot. After
the first **Apply & reboot**, open the Frame page again and apply a second time to finish the setup.

### PX4

The **Airframe** page uses the same pictures. Choose the group, then the exact airframe, then **Apply and Restart**.

## Sensors

Calibrate the sensors on the **Sensors** page:

1. **Compass**: rotate the vehicle through each orientation shown, away from metal and electronics.
2. **Accelerometer**: place the vehicle on each side as shown, holding it still each time.
3. **Level horizon**: put the vehicle level in its flying attitude and click to save.

Calibrate again after changing the flight controller's mounting, or when you fly far from where you calibrated.

## Radio

On the **Radio** page, follow the steps to move each stick and switch, so that the vehicle learns your transmitter's
range and directions. Check that every channel moves the right way afterwards.

## Flight modes

On the **Flight modes** page, assign modes to your transmitter's mode switch. Include a mode you can always recover
from, such as Loiter, Position or Hold, and know which switch position triggers Return.

## Power and battery

On the **Power** page:

- Enter the battery's cell count and capacity.
- Calibrate the voltage reading against a multimeter, and the current reading if your power module supports it.

Then enter the vehicle's real flight time on a full battery in Settings → Plan View → Battery, so the battery checks are
accurate. After a few flights AgilaLink can [learn it for you](after-flight.md#flight-time-history).

## Safety and failsafes

On the **Safety** page, decide what the vehicle does when:

- the battery runs low or becomes critical,
- the radio signal is lost,
- the telemetry link to AgilaLink is lost,
- it reaches the geofence.

Return (RTL) is the usual choice. Set the return altitude above every obstacle between the flying area and home.

## Parameters

Every setting of the flight controller is listed on the **Parameters** page. Use the search box to find one. Change
parameters only when you know what they do; most have a description shown when you select them.

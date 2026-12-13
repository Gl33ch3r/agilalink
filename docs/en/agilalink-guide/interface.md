# Finding your way around

## The left rail

The rail down the left edge switches between the main views:

| Button | View | Use it to |
| --- | --- | --- |
| Logo (top) | Tool menu | Open every tool, and see when an update is available |
| Arrow | **Fly** | Watch and control the vehicle in flight |
| Path | **Plan** | Create missions, fences and rally points |
| Sliders | **Vehicle setup** | Set up the frame, sensors, radio, modes and safety |
| Graph | **Analyze** | Download logs, inspect MAVLink messages, use the console |
| Gear (bottom) | **Settings** | Change how AgilaLink works |

In the Fly view the rail and the top bar float over the map, so the map can use the whole window.

## The top bar

From left to right:

- **Vehicle pill**: the vehicle's name and overall state, such as *Ready* or *Not ready*. Click it to see the
  preflight checklist and the vehicle's messages.
- **Where you are**: the name of the current view, such as "/ Fly".
- **Command search**: see below.
- **Status pills**: flight mode and arming state, battery, GPS satellites, link quality, RC signal and Remote ID. Click
  a pill for details and related actions. In a narrow window the pills move to a second row.

## Command search

Press <kbd>Ctrl</kbd>+<kbd>K</kbd>, or click the search box in the top bar, and start typing. You can jump to any view
or settings page, and run commands, without hunting through menus. For example:

- `plan` opens the Plan view
- `maps` opens the map settings
- `offline` finds the offline maps page

Use the arrow keys to choose a result and press Enter.

## Messages and alerts

- **Spoken alerts** announce important events: low battery, flight mode changes, and the
  [return-home alert](flying.md#return-home-alert). Set the volume and voice in Settings → General → Audio & Position.
- **Critical vehicle messages** appear in a banner at the top of the window.
- **Vehicle messages** are listed in the vehicle pill's panel in the top bar.

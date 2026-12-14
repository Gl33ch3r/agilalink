# Planning a mission

Open **Plan** from the left rail. The map takes most of the window; the panel on the right holds the plan's name, its
totals, its checks and the editor.

## The plan panel

At the top of the panel:

- **The plan's name**: click it, or the ✎ beside it, to rename the plan. Press Enter to keep the new name, or Esc to
  cancel. A saved plan's file is renamed in place. An untitled plan is saved under the new name in your missions
  folder.
- **Distance**, **Duration** and **Batteries**: the mission's totals.
- **Checks**: one line for each AgilaLink check, with a green or red dot. They are described below.
- **The next 12 hours**: the [forecast strip](#best-time-to-fly).

Below them are the tabs **Mission**, **Fence** and **Rally**, and at the bottom the file and vehicle actions: open,
save, upload and **More**.

## Create a mission

1. Set the **home position**: click the plan's start item and drag the H marker where the vehicle will take off.
   A connected vehicle sets home to where it is.
2. Add a **takeoff** item.
3. Click on the map to add **waypoints**. Each click adds one after the last.
4. Click a waypoint to edit it in the panel: altitude, speed and what to do there (hover, take a photo, change speed).
5. End the mission with **Return** or **Land**.

To move a waypoint, drag it. To insert a waypoint between two others, click the **+** that appears halfway along the
leg.

### Survey, corridor and structure scans

For mapping and inspection, add a pattern instead of single waypoints:

- **Survey**: draw an area, and AgilaLink lays out back-and-forth lines that cover it with photos.
- **Corridor scan**: draw a line, such as a road, river or power line, and it covers a strip along it.
- **Structure scan**: draw around a building or tower, and it circles it at several heights.

Choose your camera so the spacing, overlap and ground resolution are worked out for you.

### Altitude and terrain

Each waypoint's altitude can be relative to home, above mean sea level, or above the terrain under it. **Above
terrain** keeps a steady height over hills. A waypoint below the terrain is flagged in red.

## Geofence and rally points

- **Fence** tab: draw areas the vehicle must stay inside (inclusion) or keep out of (exclusion), as polygons or
  circles. Set what happens on a breach in Vehicle setup → Safety.
- **Rally** tab: add safe landing points. On Return, the vehicle goes to the nearest rally point instead of home.

## Airport no-fly zones

AgilaLink downloads the airports around your plan from OpenStreetMap and draws a red circle around each one, at the
distance you keep from airports. The default is 10 km.

The plan panel then tells you whether the mission is clear:

- *No airport within 10 km* (green): no leg comes close to an airport.
- *4.2 km from Ninoy Aquino International Airport (RPLL), closer than 10 km* (red): a leg comes too close. Move the
  mission, or get permission from the aviation authority before you fly.

The airports of an area are saved on your computer, so the zones still show without a connection after the first
download. Change the distance, or turn the zones off, in Settings → Plan View → Airports.

::: warning
The zones are drawn from OpenStreetMap and may be incomplete. They do not show temporary restrictions, military areas
or other controlled airspace. Check the official rules and notices where you fly.
:::

## Will the battery last?

The battery line compares the mission with your battery:

- *Battery lasts: the mission takes 12:40 in 6 m/s wind, the battery gives 17:30* (green).
- *Not enough battery: the mission takes 22:10 in 6 m/s wind, the battery gives 17:30 (2 batteries)* (red).

How it works:

- **The mission time** is worked out leg by leg in the **current wind** at the plan, from the weather check. A leg into
  the wind takes longer and a leg with it is quicker. A leg that the wind is too strong to fly is reported as too windy.
- **The battery time** is the flight time you set for the vehicle type, less the **reserve** you keep for landing. The
  reserve is the low-battery announcement level, 30% by default.
- With a vehicle connected, the battery's **current charge** is used instead of a full battery.
- **Batteries** in the totals shows how many fresh batteries the whole mission needs.

The wind used is the forecast at 10 m above the ground. Wind is usually stronger higher up, so leave extra margin on
windy days.

Set the flight times in Settings → Plan View → Battery, or let AgilaLink
[learn them from your flights](after-flight.md#flight-time-history).

## Best time to fly

Under the checks, a strip of 12 bars shows the next 12 hours at the plan, one bar per hour:

- **green**: wind and gusts within your limit for the vehicle type, and no rain or thunderstorm,
- **red**: too windy, rain, or a thunderstorm.

The line above it sums it up, for example *Good to fly now, until 15:00* or *Good to fly from 14:00, until 18:00*.

The forecast comes from [Open-Meteo](https://open-meteo.com) and needs an internet connection. It uses the wind limits
in Settings → Fly View → Weather, and is turned off together with the weather check.

## Save the map for offline use

If you will fly where there is no internet, download the map first:

1. Open the plan you will fly.
2. Click **More** at the bottom of the plan panel, then **Save map for offline use**.
3. The offline map editor opens, framed on the mission with a margin around it. Choose the zoom levels: higher levels
   show more detail but take more space.
4. Name the set and start the download.

The downloaded areas are listed in Settings → Maps → Offline Maps, where you can also add areas by hand, delete them
or export them to another computer.

## Upload and save

- **Upload** sends the mission, fence and rally points to the vehicle. Upload again after every change.
- **Save** keeps the plan as a file you can open later. **More → Save as KML** exports it for Google Earth.
- **More → Download** reads the mission that is on the vehicle.

# AIS forwarder for the companion computer

`ais_forwarder.py` runs on the boat's companion computer (a Raspberry Pi, Jetson or similar). It reads the AIS
receiver and sends its sentences to AgilaLink GCS over the network, so AgilaLink can show the ships around the boat
and warn when one comes close.

```
AIS receiver ──serial/USB──▶ companion computer ──Wi-Fi / 4G / mesh──▶ AgilaLink GCS
                             ais_forwarder.py      UDP or TCP, port 10110
```

Use this when the AIS receiver is wired to the companion computer. If it is wired to the flight controller instead,
ArduPilot forwards the ships itself as MAVLink `AIS_VESSEL` messages and this script is not needed.

## What you need

- An AIS receiver with an NMEA 0183 output over serial or USB, usually at 38400 baud. An RTL-SDR dongle running
  [AIS-catcher](https://github.com/jvde-github/AIS-catcher) works as well; see below.
- A marine VHF antenna, mounted as high as you can.
- Python 3.7 or newer, and pyserial for serial receivers (`sudo apt install python3-serial`).
- A network link between the companion computer and the ground station.

## Try it

Find the receiver's port: `ls /dev/ttyUSB* /dev/ttyACM*`, or `/dev/serial0` for the Raspberry Pi's own UART.

**UDP: the companion sends to the ground station.** Use the ground station's address, or the network's broadcast
address (for example `192.168.1.255`) to reach every ground station:

```sh
python3 ais_forwarder.py --serial /dev/ttyUSB0 --udp 192.168.1.50:10110
```

In AgilaLink: Settings → Fly View → Vessels (AIS) → **AIS from the companion computer** = *UDP (listen on port)*,
port `10110`.

**TCP: the ground station connects to the companion.** Useful when the ground station's address changes:

```sh
python3 ais_forwarder.py --serial /dev/ttyUSB0 --tcp-server 0.0.0.0:10110
```

In AgilaLink: **AIS from the companion computer** = *TCP (connect to host)*, **AIS server address** = the companion
computer's address, port `10110`.

Both outputs can be used at once, and `--udp` can be given several times.

Every minute the forwarder logs how many sentences it received and forwarded. Add `-v` to see each sentence.

## Run it on every boot

```sh
sudo ./install.sh "--serial /dev/ttyUSB0 --udp 192.168.1.50:10110"
```

This installs the forwarder in `/opt/ais-forwarder`, keeps the arguments in `/etc/default/ais-forwarder` and starts the
`ais-forwarder` service. Useful commands:

```sh
journalctl -u ais-forwarder -f          # follow the log
sudo nano /etc/default/ais-forwarder    # change the arguments
sudo systemctl restart ais-forwarder    # apply them
sudo systemctl disable --now ais-forwarder
```

## With an RTL-SDR and AIS-catcher

AIS-catcher decodes AIS from a cheap RTL-SDR dongle and can output the sentences over the network. Have it send UDP to
the forwarder on this computer, then forward from there:

```sh
AIS-catcher -u 127.0.0.1 10111          # NMEA to UDP port 10111 on this computer
python3 ais_forwarder.py --udp-source 10111 --udp 192.168.1.50:10110
```

If AIS-catcher serves NMEA over TCP instead, use `--tcp-source 127.0.0.1:PORT`. The AIS-catcher options change between
versions: check `AIS-catcher -h` for the ones your version uses.

AIS-catcher can also send UDP to AgilaLink directly; the forwarder adds checksum filtering, reconnection and several
outputs.

## Options

| Option | What it does |
| --- | --- |
| `--serial DEVICE` | Read an AIS receiver on a serial or USB port |
| `--baud N` | Serial speed, 38400 by default |
| `--tcp-source HOST:PORT` | Read NMEA from a TCP server |
| `--udp-source PORT` | Read NMEA arriving on a UDP port |
| `--udp HOST:PORT` | Send to a ground station over UDP; repeat for several |
| `--tcp-server HOST:PORT` | Let ground stations connect over TCP |
| `--all` | Forward every NMEA sentence, not only `!AIVDM`/`!AIVDO` |
| `--no-checksum` | Forward sentences with a bad checksum too |
| `-v` | Log every sentence |

## Troubleshooting

- **Nothing arrives**: run with `-v`. If no sentences are logged, check the port and the baud rate, and that the
  antenna is connected. If sentences are logged, check the ground station's address, the port, and its firewall.
- **Permission denied on the serial port**: add the user to the `dialout` group (`sudo usermod -aG dialout $USER`, then
  log in again). The service does this for itself.
- **Bad checksums**: usually a wrong baud rate or a poor serial connection.

## Tests

```sh
python3 -m unittest test_ais_forwarder.py
```

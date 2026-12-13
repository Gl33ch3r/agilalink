#!/bin/sh
# Install the AIS forwarder on the companion computer (Raspberry Pi OS, Ubuntu or another systemd Linux) and start it
# on every boot.
#
#   sudo ./install.sh "--serial /dev/ttyUSB0 --udp 192.168.1.50:10110"
#
# The quoted argument is what the forwarder runs with; see ais_forwarder.py --help. It is kept in
# /etc/default/ais-forwarder, which can be edited later (then: sudo systemctl restart ais-forwarder).
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root: sudo $0 \"<forwarder arguments>\"" >&2
    exit 1
fi

ARGS="${1:-}"
if [ -z "$ARGS" ]; then
    echo "Give the forwarder arguments, for example:" >&2
    echo "  sudo $0 \"--serial /dev/ttyUSB0 --udp 192.168.1.50:10110\"" >&2
    exit 1
fi

HERE="$(cd "$(dirname "$0")" && pwd)"

# pyserial, for an AIS receiver on a serial or USB port
if ! python3 -c "import serial" 2>/dev/null; then
    if command -v apt-get >/dev/null 2>&1; then
        apt-get install -y python3-serial
    else
        echo "Install pyserial for --serial (python3 -m pip install pyserial)" >&2
    fi
fi

install -d /opt/ais-forwarder
install -m 0755 "$HERE/ais_forwarder.py" /opt/ais-forwarder/ais_forwarder.py
printf 'AIS_FORWARDER_ARGS="%s"\n' "$ARGS" > /etc/default/ais-forwarder
install -m 0644 "$HERE/ais-forwarder.service" /etc/systemd/system/ais-forwarder.service

systemctl daemon-reload
systemctl enable --now ais-forwarder
echo "Installed. Follow it with: journalctl -u ais-forwarder -f"

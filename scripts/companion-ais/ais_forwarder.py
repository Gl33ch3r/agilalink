#!/usr/bin/env python3
"""Forward AIS sentences from a receiver on the companion computer to AgilaLink GCS.

Reads the NMEA 0183 sentences an AIS receiver outputs (!AIVDM for other ships, !AIVDO for the own ship) and sends
them over the network to AgilaLink, which shows the ships on the Fly view map and warns of close approaches.

Source, pick one:
  --serial DEVICE         an AIS receiver on a serial or USB port (needs pyserial)
  --tcp-source HOST:PORT  a program that serves NMEA over TCP, such as AIS-catcher with an RTL-SDR
  --udp-source PORT       a program that sends NMEA to this computer over UDP

Outputs, any number:
  --udp HOST:PORT         send each sentence to AgilaLink, with AIS set to "UDP (listen on port)"
  --tcp-server HOST:PORT  let AgilaLink connect, with AIS set to "TCP (connect to host)"

Examples:
  ais_forwarder.py --serial /dev/ttyUSB0 --udp 192.168.1.50:10110
  ais_forwarder.py --serial /dev/serial0 --baud 38400 --tcp-server 0.0.0.0:10110
  ais_forwarder.py --tcp-source 127.0.0.1:5012 --udp 192.168.1.255:10110

Only the Python standard library is needed, plus pyserial for --serial (apt install python3-serial).
"""

from __future__ import annotations

import argparse
import logging
import queue
import signal
import socket
import sys
import threading
import time

LOG = logging.getLogger("ais_forwarder")

DEFAULT_PORT = 10110
MAX_LINE = 1024
RETRY_SECONDS = 5
STATS_SECONDS = 60


def checksum_ok(sentence: str) -> bool:
    """Whether the checksum after '*' matches; a sentence without one is accepted."""
    star = sentence.rfind("*")
    if star < 0:
        return True
    value = 0
    for character in sentence[1:star]:
        value ^= ord(character)
    try:
        return int(sentence[star + 1:star + 3], 16) == value
    except ValueError:
        return False


def is_wanted(sentence: str, everything: bool) -> bool:
    """AIS sentences, or every NMEA sentence when everything is set."""
    if everything:
        return sentence[:1] in ("!", "$")
    return sentence.startswith(("!AIVDM", "!AIVDO"))


class LineSplitter:
    """Splits a byte stream into lines, keeping an unfinished one for the next bytes."""

    def __init__(self) -> None:
        self._buffer = b""

    def feed(self, data: bytes) -> list[str]:
        self._buffer += data
        lines = []
        while b"\n" in self._buffer:
            line, self._buffer = self._buffer.split(b"\n", 1)
            text = line.strip().decode("ascii", errors="ignore")
            if text:
                lines.append(text)
        # Noise without line ends must not grow without bound
        if len(self._buffer) > MAX_LINE:
            self._buffer = b""
        return lines


def parse_address(text: str, default_host: str = "") -> tuple[str, int]:
    """HOST:PORT, or just PORT."""
    if ":" in text:
        host, port = text.rsplit(":", 1)
    else:
        host, port = default_host, text
    return host, int(port)


class Stats:
    def __init__(self) -> None:
        self.lock = threading.Lock()
        self.received = 0
        self.forwarded = 0
        self.bad_checksum = 0

    def report(self) -> str:
        with self.lock:
            return "received %d, forwarded %d, bad checksum %d" % (self.received, self.forwarded, self.bad_checksum)


# ---------------------------------------------------------------------------------------------------------------------
# Sources: each runs on its own thread, reconnects on failure and puts complete sentences on the queue
# ---------------------------------------------------------------------------------------------------------------------

def serial_source(device: str, baud: int, lines: "queue.Queue[str]", stop: threading.Event) -> None:
    try:
        import serial  # pyserial
    except ImportError:
        LOG.error("--serial needs pyserial: sudo apt install python3-serial (or pip install pyserial)")
        stop.set()
        return

    while not stop.is_set():
        try:
            with serial.Serial(device, baud, timeout=1) as port:
                LOG.info("Reading AIS from %s at %d baud", device, baud)
                splitter = LineSplitter()
                while not stop.is_set():
                    for line in splitter.feed(port.read(port.in_waiting or 1)):
                        lines.put(line)
        except (OSError, serial.SerialException) as error:
            LOG.warning("Serial %s: %s; trying again in %d s", device, error, RETRY_SECONDS)
            stop.wait(RETRY_SECONDS)


def tcp_source(host: str, port: int, lines: "queue.Queue[str]", stop: threading.Event) -> None:
    while not stop.is_set():
        try:
            with socket.create_connection((host, port), timeout=10) as connection:
                connection.settimeout(1)
                LOG.info("Reading AIS from tcp://%s:%d", host, port)
                splitter = LineSplitter()
                while not stop.is_set():
                    try:
                        data = connection.recv(4096)
                    except socket.timeout:
                        continue
                    if not data:
                        raise ConnectionError("closed by the server")
                    for line in splitter.feed(data):
                        lines.put(line)
        except OSError as error:
            LOG.warning("TCP source %s:%d: %s; trying again in %d s", host, port, error, RETRY_SECONDS)
            stop.wait(RETRY_SECONDS)


def udp_source(port: int, lines: "queue.Queue[str]", stop: threading.Event) -> None:
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as receiver:
        receiver.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        receiver.bind(("", port))
        receiver.settimeout(1)
        LOG.info("Reading AIS from UDP port %d", port)
        while not stop.is_set():
            try:
                data, _ = receiver.recvfrom(65535)
            except socket.timeout:
                continue
            # A datagram may hold several sentences, the last maybe without its line end
            splitter = LineSplitter()
            for line in splitter.feed(data + b"\n"):
                lines.put(line)


# ---------------------------------------------------------------------------------------------------------------------
# Outputs
# ---------------------------------------------------------------------------------------------------------------------

class UdpOutput:
    def __init__(self, host: str, port: int) -> None:
        self.address = (host, port)
        self.socket = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        # Lets a broadcast address such as 192.168.1.255 reach every ground station on the network
        self.socket.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
        LOG.info("Sending AIS to udp://%s:%d", host, port)

    def send(self, data: bytes) -> None:
        try:
            self.socket.sendto(data, self.address)
        except OSError as error:
            # The ground station may not be on the network yet: keep going
            LOG.debug("UDP %s:%d: %s", self.address[0], self.address[1], error)


class TcpServerOutput:
    """Serves the sentences to every connected client, such as AgilaLink in TCP mode."""

    def __init__(self, host: str, port: int, stop: threading.Event) -> None:
        self.clients: list[socket.socket] = []
        self.lock = threading.Lock()
        self.server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self.server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.server.bind((host, port))
        self.server.listen(8)
        self.server.settimeout(1)
        self.stop = stop
        LOG.info("Serving AIS on tcp://%s:%d", host or "0.0.0.0", port)
        threading.Thread(target=self._accept, name="tcp-accept", daemon=True).start()

    def _accept(self) -> None:
        while not self.stop.is_set():
            try:
                client, address = self.server.accept()
            except socket.timeout:
                continue
            except OSError:
                return
            client.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
            client.settimeout(2)
            with self.lock:
                self.clients.append(client)
            LOG.info("Ground station connected from %s:%d", address[0], address[1])

    def send(self, data: bytes) -> None:
        with self.lock:
            for client in list(self.clients):
                try:
                    client.sendall(data)
                except OSError:
                    LOG.info("Ground station disconnected")
                    self.clients.remove(client)
                    client.close()


# ---------------------------------------------------------------------------------------------------------------------

def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--serial", metavar="DEVICE", help="serial device of the AIS receiver, e.g. /dev/ttyUSB0")
    source.add_argument("--tcp-source", metavar="HOST:PORT", help="read NMEA from a TCP server")
    source.add_argument("--udp-source", metavar="PORT", type=int, help="read NMEA arriving on this UDP port")
    parser.add_argument("--baud", type=int, default=38400, help="serial speed (default 38400, the AIS standard)")
    parser.add_argument("--udp", metavar="HOST:PORT", action="append", default=[],
                        help="send to the ground station over UDP; repeat for several")
    parser.add_argument("--tcp-server", metavar="HOST:PORT",
                        help="let ground stations connect over TCP, e.g. 0.0.0.0:%d" % DEFAULT_PORT)
    parser.add_argument("--all", action="store_true", help="forward every NMEA sentence, not only AIS")
    parser.add_argument("--no-checksum", action="store_true", help="forward sentences with a bad checksum too")
    parser.add_argument("--verbose", "-v", action="store_true", help="log every sentence")
    args = parser.parse_args(argv)
    if not args.udp and not args.tcp_server:
        parser.error("give at least one output: --udp HOST:PORT or --tcp-server HOST:PORT")
    return args


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    logging.basicConfig(level=logging.DEBUG if args.verbose else logging.INFO,
                        format="%(asctime)s %(levelname)s %(message)s")

    stop = threading.Event()
    signal.signal(signal.SIGINT, lambda *_: stop.set())
    signal.signal(signal.SIGTERM, lambda *_: stop.set())

    outputs = [UdpOutput(*parse_address(target)) for target in args.udp]
    if args.tcp_server:
        outputs.append(TcpServerOutput(*parse_address(args.tcp_server, "0.0.0.0"), stop))

    lines: "queue.Queue[str]" = queue.Queue(maxsize=10000)
    if args.serial:
        reader = threading.Thread(target=serial_source, args=(args.serial, args.baud, lines, stop), daemon=True)
    elif args.tcp_source:
        host, port = parse_address(args.tcp_source)
        reader = threading.Thread(target=tcp_source, args=(host, port, lines, stop), daemon=True)
    else:
        reader = threading.Thread(target=udp_source, args=(args.udp_source, lines, stop), daemon=True)
    reader.start()

    stats = Stats()
    next_report = time.monotonic() + STATS_SECONDS
    while not stop.is_set():
        try:
            sentence = lines.get(timeout=1)
        except queue.Empty:
            sentence = None

        if sentence is not None and is_wanted(sentence, args.all):
            with stats.lock:
                stats.received += 1
            if not args.no_checksum and not checksum_ok(sentence):
                with stats.lock:
                    stats.bad_checksum += 1
                LOG.debug("Bad checksum: %s", sentence)
            else:
                data = (sentence + "\r\n").encode("ascii")
                for output in outputs:
                    output.send(data)
                with stats.lock:
                    stats.forwarded += 1
                LOG.debug("%s", sentence)

        if time.monotonic() >= next_report:
            LOG.info("AIS sentences: %s", stats.report())
            next_report = time.monotonic() + STATS_SECONDS

    LOG.info("Stopped. AIS sentences: %s", stats.report())
    return 0


if __name__ == "__main__":
    sys.exit(main())

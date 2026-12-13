"""Tests for ais_forwarder.py: python3 -m unittest test_ais_forwarder.py"""

import socket
import threading
import time
import unittest

import ais_forwarder as forwarder

CLASS_A = "!AIVDM,1,1,,B,177KQJ5000G?tO`K>RA1wUbN0TKH,0*5C"


class ChecksumTest(unittest.TestCase):
    def test_valid(self):
        self.assertTrue(forwarder.checksum_ok(CLASS_A))

    def test_invalid(self):
        self.assertFalse(forwarder.checksum_ok(CLASS_A[:-1] + "D"))
        self.assertFalse(forwarder.checksum_ok("!AIVDM,1,1,,B,x,0*ZZ"))

    def test_without_checksum(self):
        self.assertTrue(forwarder.checksum_ok("!AIVDM,1,1,,B,x,0"))


class FilterTest(unittest.TestCase):
    def test_ais_only(self):
        self.assertTrue(forwarder.is_wanted(CLASS_A, False))
        self.assertTrue(forwarder.is_wanted("!AIVDO,1,1,,A,x,0", False))
        self.assertFalse(forwarder.is_wanted("$GPGGA,123519", False))

    def test_everything(self):
        self.assertTrue(forwarder.is_wanted("$GPGGA,123519", True))
        self.assertFalse(forwarder.is_wanted("garbage", True))


class LineSplitterTest(unittest.TestCase):
    def test_split(self):
        splitter = forwarder.LineSplitter()
        self.assertEqual(splitter.feed(b"!AIVDM,1\r\n\r\n!AIV"), ["!AIVDM,1"])
        self.assertEqual(splitter.feed(b"DM,2\n"), ["!AIVDM,2"])

    def test_noise_is_dropped(self):
        splitter = forwarder.LineSplitter()
        self.assertEqual(splitter.feed(b"x" * (forwarder.MAX_LINE + 1)), [])
        self.assertEqual(splitter.feed(b"!AIVDM\n"), ["!AIVDM"])


class AddressTest(unittest.TestCase):
    def test_parse(self):
        self.assertEqual(forwarder.parse_address("192.168.1.50:10110"), ("192.168.1.50", 10110))
        self.assertEqual(forwarder.parse_address("10110", "0.0.0.0"), ("0.0.0.0", 10110))


class TcpServerTest(unittest.TestCase):
    def test_sends_to_connected_client(self):
        stop = threading.Event()
        server = forwarder.TcpServerOutput("127.0.0.1", 0, stop)
        port = server.server.getsockname()[1]
        try:
            with socket.create_connection(("127.0.0.1", port), timeout=5) as client:
                deadline = time.monotonic() + 5
                while not server.clients and time.monotonic() < deadline:
                    time.sleep(0.05)
                server.send((CLASS_A + "\r\n").encode("ascii"))
                self.assertEqual(client.recv(1024), (CLASS_A + "\r\n").encode("ascii"))
        finally:
            stop.set()
            server.server.close()


if __name__ == "__main__":
    unittest.main()

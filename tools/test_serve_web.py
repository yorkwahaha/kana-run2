"""Exercise the preview server against a temporary export directory."""
from functools import partial
from http.client import HTTPConnection
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Thread
import unittest

from serve_web import Handler, Server


class PreviewTest(unittest.TestCase):
    def setUp(self):
        self.directory = TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        handler = partial(Handler, directory=self.directory.name)
        self.server = Server(("127.0.0.1", 0), handler)
        thread = Thread(target=self.server.serve_forever, kwargs={"poll_interval": 0.01})
        thread.start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(thread.join)
        self.addCleanup(self.server.shutdown)

    def request(self, method, path):
        connection = HTTPConnection(*self.server.server_address, timeout=3)
        try:
            connection.request(method, path)
            response = connection.getresponse()
            body = response.read()
            return response.status, body
        finally:
            connection.close()

    def add_file(self, relative):
        entry = self.root / relative
        entry.parent.mkdir(parents=True, exist_ok=True)
        entry.write_text("release file", encoding="ascii")

    def test_serves_game_and_licenses(self):
        for file in (
            "index.html", "index.png", "index.icon.png", "index.apple-touch-icon.png",
            "index.js", "kr2_123.js", "kr2_123.wasm", "kr2_123.pck",
            "kr2_123.audio.worklet.js", "kr2_123.audio.position.worklet.js",
            "licenses/OFL-NotoSansTC.txt", "licenses/OFL-ZenMaruGothic.txt",
            "licenses/Godot-LICENSE.txt", "licenses/Godot-COPYRIGHT.txt",
        ):
            self.add_file(file)
            with self.subTest(file=file):
                self.assertEqual(self.request("GET", "/" + file), (200, b"release file"))
        self.assertEqual(self.request("HEAD", "/?build=123"), (200, b""))

    def test_denies_files_outside_export_list(self):
        for file in (".preview-state/status", "notes.txt", "index.png.import", "licenses/draft.txt"):
            self.add_file(file)
            with self.subTest(file=file):
                self.assertEqual(self.request("HEAD", "/" + file), (404, b""))
        self.assertEqual(self.request("HEAD", "/licenses/"), (404, b""))

    def test_missing_index_does_not_list_directory(self):
        self.add_file("notes.txt")
        self.assertEqual(self.request("HEAD", "/"), (404, b""))

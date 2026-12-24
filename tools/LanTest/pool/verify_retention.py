"""Offline fixtures. No game, installed queue or real reports are accessed."""
import json
import os
from pathlib import Path
import tempfile
import time
import unittest
from datetime import datetime, timezone
from unittest.mock import patch

import retention as rt


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data), encoding="utf-8")


def iso(t):
    return datetime.fromtimestamp(t, timezone.utc).isoformat()


class Retention(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.base = Path(self.tmp.name)
        self.pool = self.base / "pool"
        self.reports = self.base / "reports"
        self.folder = self.pool / "A/sessions/20261220-190000-A-abcdef"
        self.game = self.pool / "A/Game"
        self.ticket = self.pool / "queue" / ("0" * 19 + "-" + "a" * 32 + ".json")
        self.t = time.time()
        self.m = dict(automated=True, ownerId="one", runnerPid=os.getppid(), autoJoin=True, environment="A", clients=1,
                      gamePath=str(self.game), session=str(self.folder), queueTicket=str(self.ticket),
                      mapSnapshot=str(self.pool / "snapshots" / ("b"*32) / "map.w3x"),
                      gameMap=str(self.game / "Maps/Test" / (self.folder.name + ".w3x")),
                      clientLogDirectory=str(self.game / "project/logs"), clientPids=[42],
                      startedUtc=iso(self.t-10), clientProcesses=[
                          dict(pid=42, creationUtcTicks=str(int((self.t-5)*1e7)+621355968000000000))])
        self.q = dict(id=self.ticket.stem, ownerId="one", environment="A", state="FINISHED",
                      runnerPid=os.getppid(), heartbeatUtc=iso(self.t), sessionPath=str(self.folder),
                      map=self.m["mapSnapshot"])
        write(self.folder / "session.json", self.m)
        write(self.ticket, self.q)
        write(self.folder / "result.json", dict(status="PASS", logDirectory=str(self.folder/"project/logs")))
        write(self.folder / "cleanup.json", dict(success=True, utc=iso(self.t+3), ownerId="one", errors=[]))
        write(self.folder / "map-cleanup.json", dict(map=self.m["gameMap"], success=True))

    def preview(self, keep=False):
        self.image = self.reports / "Fixture/UI截图/scene" / (self.folder.name + ".jpg")
        self.frame = self.folder / "render.ppm"
        self.image.parent.mkdir(parents=True)
        self.frame.write_bytes(b"original")
        self.image.write_bytes(b"published")
        write(self.folder / "capture.json", dict(verified=True, preview=str(self.image), keepRawFrame=keep,
                                                rawSha256=rt.sha(self.frame), jpegSha256=rt.sha(self.image)))

    def finish(self):
        write(self.ticket, dict(self.q, state="RUNNING", sessionPath=None))
        return rt.complete(self.pool, self.folder, self.reports)

    def sweep(self, days=8, apply=True):
        return rt.sweep(self.pool, apply, self.t + days * rt.DAY)

    def test_preview(self):
        self.preview()
        self.assertEqual(self.finish()["rawBytes"], 8)
        self.assertFalse(self.frame.exists())
        self.assertTrue(self.image.exists())

    def test_keep(self):
        self.preview(True)
        self.finish()
        write(self.ticket, self.q)
        self.sweep(90)
        self.assertTrue(self.frame.exists())
        # An explicitly archived raw file no longer pins the remaining metadata.
        self.frame.rename(self.base / "archived.ppm")
        self.assertIn("PASS", self.sweep(90))
        self.assertTrue((self.base / "archived.ppm").is_file())

    def test_storage_report(self):
        (self.base / "root.log").write_bytes(b"123")
        (self.game / "Maps").mkdir(parents=True)
        (self.game / "Maps/example.w3x").write_bytes(b"1234")
        info = rt.usage(self.base)
        files = [p for p in self.base.rglob("*") if p.is_file()]
        self.assertEqual(info["usedBytes"], sum(p.stat().st_size for p in files))
        self.assertEqual(info["fileCount"], len(files))
        self.assertEqual(info["skipped"], 0)
        self.assertEqual(info["byDirectory"]["pool/A/Game"], 4)
        self.assertEqual(info["byDirectory"]["(root)"], 3)

    def test_changed_jpeg(self):
        self.preview()
        self.image.write_bytes(b"wrong")
        self.assertTrue(self.finish()["preserved"])
        self.assertTrue(self.frame.exists())

    def test_missing_jpeg(self):
        self.preview()
        self.image.unlink()
        self.assertTrue(self.finish()["preserved"])
        self.assertTrue(self.frame.exists())

    def test_changed_frame(self):
        self.preview()
        self.frame.write_bytes(b"new")
        self.assertTrue(self.finish()["preserved"])
        self.assertTrue(self.frame.exists())

    def test_plugin_copy(self):
        folder = self.game / "jass_plugin/alpha" / datetime.fromtimestamp(self.t).date().isoformat() / "42"
        folder.mkdir(parents=True)
        dll = folder / "jass.dll"
        dll.write_bytes(b"fixture")
        with patch.object(rt, "PLUGIN_HASHES", {"jass.dll": rt.sha(dll)}):
            self.assertEqual(self.finish()["pluginBytes"], 7)
        self.assertFalse(folder.exists())

    def test_other_plugin(self):
        folder = self.game / "jass_plugin/alpha" / datetime.fromtimestamp(self.t).date().isoformat() / "42"
        folder.mkdir(parents=True)
        (folder / "custom.dll").write_bytes(b"fixture")
        self.assertTrue(self.finish()["preserved"])
        self.assertTrue((folder / "custom.dll").exists())

    def test_timeout_or_failure(self):
        self.preview()
        write(self.folder / "result.json", dict(status="FAIL", message="timeout", logDirectory=str(self.folder/"logs")))
        self.finish()
        write(self.ticket, self.q)
        self.sweep(29)
        self.assertTrue(self.frame.exists())
        self.sweep(31)
        self.assertFalse(self.folder.exists())
        self.assertTrue(self.image.exists())

    def test_closed_history(self):
        self.sweep(6)
        self.assertIn("PASS", self.sweep(apply=False))
        self.assertTrue(self.folder.exists())
        self.assertIn("PASS", self.sweep())
        self.assertFalse(self.ticket.exists())
        self.assertFalse(self.folder.exists())
        self.assertEqual(self.sweep()["bytes"], 0)

    def test_smoke(self):
        self.preview()
        write(self.folder / "result.json", dict(status="SMOKE", logDirectory=str(self.folder / "logs")))
        self.finish()
        self.assertFalse(self.frame.exists())
        write(self.ticket, self.q)
        self.assertIn("SMOKE", self.sweep())

    def test_foreign_or_active(self):
        for field in (dict(ownerId="other"), dict(state="WAITING"), dict(state="RUNNING"),
                      dict(state="CANCELLED"), dict(runnerPid=12345678), dict(sessionPath=str(self.base))):
            write(self.ticket, dict(self.q, **field))
            self.sweep(90)
            self.assertTrue(self.folder.exists())
            self.assertTrue(self.ticket.exists())

    def test_missing_or_failed_cleanup(self):
        for field in (dict(success=False), dict(success=True, ownerId="stale"), {}):
            write(self.folder / "cleanup.json", field)
            self.sweep(90)
            self.assertTrue(self.ticket.exists())

    def test_hard_link(self):
        link = self.folder / "room.log"
        os.link(self.folder / "cleanup.json", link)
        self.sweep()
        self.assertTrue(link.exists())

    def test_pin_unknown_file_or_snapshot(self):
        for path in (self.folder/".keep", self.folder/"user.txt", Path(self.m["mapSnapshot"])):
            write(path, {})
            self.sweep(90)
            self.assertTrue(self.folder.exists())
            path.unlink()

    def test_deferred_queue(self):
        write(self.ticket, dict(self.q, state="DEFERRED", sessionPath=None, environment=None))
        self.assertEqual(self.sweep()["standaloneTickets"], 1)
        self.assertTrue(self.folder.exists())

    def test_incomplete_ownership(self):
        for field in (dict(autoJoin=False), dict(clients=2), dict(clientPids=[]),
                      dict(gamePath=str(self.base)), dict(mapSnapshot=str(self.base/'map.w3x'))):
            write(self.folder / "session.json", dict(self.m, **field))
            with self.assertRaises(ValueError):
                self.finish()
            self.assertTrue(self.folder.exists())

    def test_unsafe_ticket(self):
        for change in (dict(map=str(self.base/'map.w3x')), dict(runnerPid=1), dict(state="FINISHED")):
            write(self.ticket, dict(dict(self.q, state="RUNNING", sessionPath=None), **change))
            with self.assertRaises(ValueError):
                rt.complete(self.pool, self.folder, self.reports)
        self.ticket.unlink()
        self.assertEqual(self.sweep()["bytes"], 0)

    def test_leftover_snapshot_manifest(self):
        write(Path(self.m["mapSnapshot"]).with_name("snapshot.json"), {})
        self.assertEqual(self.sweep()["bytes"], 0)

    def test_prior_cleanup_failure(self):
        write(self.folder / "cleanup-first-failure.json", {})
        self.assertEqual(self.sweep(90)["bytes"], 0)

    def test_crash_evidence(self):
        crash = self.folder / "2026-12-20 19.00.00 Crash.dmp"
        crash.write_bytes(b"deterministic test fixture")
        self.assertEqual(self.sweep(90)["bytes"], 0)
        write(self.folder / "result.json", dict(status="FAIL", message="crash", logDirectory="logs"))
        self.assertEqual(self.sweep(29)["bytes"], 0)
        self.assertTrue(crash.exists())
        self.assertEqual(self.sweep(31)["FAIL"], 1)
        self.assertFalse(crash.exists())

    def test_unknown_crash_file(self):
        write(self.folder / "result.json", dict(status="FAIL", logDirectory="logs"))
        write(self.folder / "My Crash.txt", {})
        self.assertEqual(self.sweep(90)["protectedReasons"], {"extra file": 1})

    def test_untagged_standalone_ticket(self):
        for field in (dict(ownerId=" "), dict(runnerPid=None)):
            write(self.ticket, dict(self.q, state="DEFERRED", sessionPath=None, environment=None, **field))
            self.assertEqual(self.sweep(90)["bytes"], 0)
            self.assertTrue(self.ticket.exists())

    def test_failed_adapter_or_log_publication(self):
        for data in (dict(status="PASS"), dict(status="FAIL", finalizationFailed=True, logDirectory="logs")):
            write(self.folder / "result.json", data)
            self.assertEqual(self.sweep(90)["bytes"], 0)

    def test_malformed_log_root(self):
        for log in (str(self.game), str(self.base), str(self.game / "../escape")):
            write(self.folder / "session.json", dict(self.m, clientLogDirectory=log))
            self.assertEqual(self.sweep(90)["bytes"], 0)

    def test_requested_raw_on_failure(self):
        self.preview(True)
        write(self.folder / "result.json", dict(status="FAIL", logDirectory="logs"))
        self.assertEqual(self.sweep(90)["pinned"], 1)
        self.assertTrue(self.frame.exists())

    def test_plugin_outside_client_lifetime(self):
        folder = self.game / "jass_plugin/alpha" / datetime.fromtimestamp(self.t).date().isoformat() / "42"
        folder.mkdir(parents=True)
        dll = folder / "jass.dll"
        dll.write_bytes(b"fixture")
        os.utime(dll, (self.t-90, self.t-90))
        with patch.object(rt, "PLUGIN_HASHES", {"jass.dll": rt.sha(dll)}):
            self.assertTrue(self.finish()["preserved"])
        self.assertTrue(dll.is_file())


if __name__ == "__main__":
    unittest.main(verbosity=2)

"""Non-root integration checks; the installer sees only disposable homes."""

import json
import runpy
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
from pathlib import Path

INSTALLER = Path(__file__).resolve().parents[1] / "scripts/dotfiles.py"


class Dotfiles(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.home = self.root / "home"
        self.home.mkdir()
        self.a = self.root / "a"
        self.b = self.root / "b"
        self.a.write_text("first")
        self.b.write_text("second")

    def file(self, target, source=None, writable=False):
        return dict(target=target, source=str(source or self.a), writable=writable)

    def apply(self, *files, home=None, conflict=False):
        manifest = self.root / "manifest.json"
        manifest.write_text(json.dumps(files))
        result = subprocess.run(
            [sys.executable, "-I", "-B", INSTALLER, home or self.home, manifest],
            capture_output=True, text=True,
        )
        if conflict:
            self.assertNotEqual(result.returncode, 0)
        else:
            self.assertEqual(result.returncode, 0, result.stderr)

    def test_switch_rollback_and_retirement(self):
        first = self.file(".config/editor/config")
        link = self.home / first["target"]
        self.apply(first)
        self.assertEqual(link.readlink(), self.a)
        before = link.lstat()
        self.apply(first)
        self.assertEqual(link.lstat(), before)
        self.apply(self.file(first["target"], self.b), self.file("new"))
        self.assertEqual(link.readlink(), self.b)
        self.apply(first)
        self.assertFalse((self.home / "new").is_symlink())
        self.assertEqual(link.readlink(), self.a)
        self.apply()
        self.assertFalse(link.is_symlink())
        self.assertTrue(link.parent.is_dir())

    def test_writable_seed(self):
        self.a.chmod(0o755)
        seed = self.file("tool", writable=True)
        self.apply(seed)
        tool = self.home / "tool"
        self.assertFalse(tool.is_symlink())
        self.assertEqual(tool.stat().st_mode & 0o777, 0o700)
        tool.write_text("local edits")
        self.apply(self.file("tool", self.b, writable=True))
        self.apply()
        self.apply(seed)
        self.assertEqual(tool.read_text(), "local edits")
        tool.unlink()
        self.apply(seed)
        self.assertFalse(tool.exists())

    def test_seed_to_link_requires_explicit_removal(self):
        self.apply(self.file("config", writable=True))
        self.apply(self.file("config"), conflict=True)
        self.assertFalse((self.home / "config").is_symlink())
        (self.home / "config").unlink()
        self.apply(self.file("config"))
        self.assertEqual((self.home / "config").readlink(), self.a)
        self.apply()

    def test_seed_failure_can_be_retried(self):
        entry = self.file("tool", writable=True)
        manifest = self.root / "seed.json"
        manifest.write_text(json.dumps([entry]))
        install = runpy.run_path(str(INSTALLER))["main"]
        with patch("os.link", side_effect=FileExistsError("simulated collision")):
            with self.assertRaises(FileExistsError):
                install(self.home, manifest)
        self.apply(entry)
        self.assertEqual((self.home / "tool").read_text(), "first")

    def test_invalid_records_fail_closed(self):
        self.apply(self.file("link"))
        journal = self.home / ".local/state/everything-nix/ownership.json"
        state = json.loads(journal.read_text())
        for invalid in [
            {**state, "version": 2},
            {**state, "links": {"link": str(self.a)}},
            {**state, "seeds": ["link"]},
        ]:
            journal.write_text(json.dumps(invalid))
            self.apply(conflict=True)
            self.assertEqual((self.home / "link").readlink(), self.a)

    def test_foreign_files_and_stow_links(self):
        other = self.home / "z"
        other.write_text("mine")
        self.apply(self.file("a"), self.file("z", writable=True), conflict=True)
        self.assertEqual(other.read_text(), "mine")
        self.assertFalse((self.home / "a").exists())
        other.unlink()
        other.symlink_to(self.a)
        self.apply(self.file("z"), conflict=True)
        self.assertEqual(other.readlink(), self.a)

    def test_modified_managed_link(self):
        self.apply(self.file("link"))
        link = self.home / "link"
        link.unlink()
        link.symlink_to("elsewhere")
        self.apply(conflict=True)
        self.assertEqual(str(link.readlink()), "elsewhere")

    def test_parent_escape(self):
        (self.home / "escape").symlink_to(self.root)
        for target in ["escape/out", "../out", str(self.root / "out")]:
            self.apply(self.file(target), conflict=True)
        self.assertFalse((self.root / "out").exists())

    def test_independent_homes(self):
        second = self.root / "second"
        second.mkdir()
        self.apply(self.file("config"))
        self.apply(self.file("config", self.b), home=second)
        self.apply()
        self.assertEqual((second / "config").readlink(), self.b)

    def test_interrupted_switch(self):
        self.apply(self.file("link"))
        journal = self.home / ".local/state/everything-nix/ownership.json"
        state = json.loads(journal.read_text())
        state["links"]["link"].append(str(self.b))
        journal.write_text(json.dumps(state))
        (self.home / "link").unlink()
        self.apply(self.file("link", self.b))
        self.assertEqual((self.home / "link").readlink(), self.b)
        self.apply(self.file("link"))
        self.assertEqual((self.home / "link").readlink(), self.a)


if __name__ == "__main__":
    unittest.main()

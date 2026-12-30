"""Isolated unit tests for scripts/sync-hermes."""
import importlib.machinery
import importlib.util
import io
import os
from pathlib import Path
import stat
import tempfile
import unittest
from contextlib import redirect_stdout

import yaml

loader = importlib.machinery.SourceFileLoader(
    "sync_hermes",
    str(Path(__file__).resolve().parents[1] / "sync-hermes"),
)
spec = importlib.util.spec_from_loader(loader.name, loader)
m = importlib.util.module_from_spec(spec)
loader.exec_module(m)


class SyncHermesTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="sync-hermes-test-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.home = self.root / "home"
        self.source = self.root / "source"
        self.home.mkdir()
        self.source.mkdir()

        (self.source / "default.yaml").write_text(
            yaml.safe_dump(
                {
                    "gateway": {"multiplex_profiles": True},
                    "platforms": {"webhook": {"enabled": True}},
                    "plugins": {"enabled": ["google", "herdr-agent-state"]},
                },
                sort_keys=False,
            ),
            encoding="utf-8",
        )
        (self.source / "edith.yaml").write_text(
            yaml.safe_dump(
                {
                    "model": {"default": "gpt-6.2-sol", "provider": "openai-codex"},
                    "skills": {"external_dirs": "~/.agents/skills"},
                    "mcp_servers": {
                        "raindrop": {
                            "command": "bash",
                            "args": ["-c", "source ${HOME}/.config/raindrop.env && exec npx mcp"],
                            "enabled": True,
                        },
                        "zotero": {
                            "command": "${HOME}/.cargo/bin/zotero-mcp",
                            "enabled": True,
                        },
                    },
                },
                sort_keys=False,
            ),
            encoding="utf-8",
        )

        self.default_target = self.home / ".hermes" / "config.yaml"
        self.edith_target = self.home / ".hermes" / "profiles" / "edith" / "config.yaml"
        self.default_target.parent.mkdir(parents=True)
        self.edith_target.parent.mkdir(parents=True)

        self.default_target.write_text(
            yaml.safe_dump(
                {
                    "_config_version": 61,
                    "gateway": {"service_install_choice": "install"},
                    "voice": {"voice_chat_mode": "chained"},
                },
                sort_keys=False,
            ),
            encoding="utf-8",
        )
        os.chmod(self.default_target, 0o600)

        self.edith_target.write_text(
            yaml.safe_dump(
                {
                    "_config_version": 61,
                    "telemetry": {"shared_metrics": {"enabled": True}},
                    "mcp_servers": {"custom": {"command": "echo", "enabled": True}},
                },
                sort_keys=False,
            ),
            encoding="utf-8",
        )
        os.chmod(self.edith_target, 0o600)

    def test_check_dry_run_apply_idempotence_and_preservation(self):
        out = io.StringIO()
        with redirect_stdout(out):
            rc = m.run_check(self.home, self.source, None)
        self.assertEqual(rc, 1)
        self.assertIn("[DIFF] default:", out.getvalue())
        self.assertIn("[DIFF] edith:", out.getvalue())

        before_default = self.default_target.read_bytes()
        before_edith = self.edith_target.read_bytes()

        out = io.StringIO()
        with redirect_stdout(out):
            rc = m.run_apply(self.home, self.source, None, dry_run=True)
        self.assertEqual(rc, 0)
        self.assertIn("[DRY-RUN]", out.getvalue())
        self.assertEqual(self.default_target.read_bytes(), before_default)
        self.assertEqual(self.edith_target.read_bytes(), before_edith)
        self.assertFalse((self.home / ".dotfiles-backup").exists())

        out = io.StringIO()
        with redirect_stdout(out):
            rc = m.run_apply(self.home, self.source, None, dry_run=False)
        self.assertEqual(rc, 0)
        self.assertIn("[APPLIED] default:", out.getvalue())
        self.assertIn("[APPLIED] edith:", out.getvalue())

        merged_default = yaml.safe_load(self.default_target.read_text(encoding="utf-8"))
        self.assertEqual(merged_default["_config_version"], 61)
        self.assertEqual(merged_default["gateway"]["service_install_choice"], "install")
        self.assertTrue(merged_default["gateway"]["multiplex_profiles"])
        self.assertEqual(merged_default["voice"]["voice_chat_mode"], "chained")
        self.assertEqual(stat.S_IMODE(self.default_target.stat().st_mode), 0o600)

        merged_edith = yaml.safe_load(self.edith_target.read_text(encoding="utf-8"))
        self.assertEqual(merged_edith["_config_version"], 61)
        self.assertEqual(merged_edith["telemetry"], {"shared_metrics": {"enabled": True}})
        self.assertEqual(merged_edith["mcp_servers"]["custom"], {"command": "echo", "enabled": True})
        self.assertEqual(
            merged_edith["mcp_servers"]["zotero"]["command"],
            f"{self.home}/.cargo/bin/zotero-mcp",
        )
        self.assertEqual(
            merged_edith["mcp_servers"]["raindrop"]["args"][1],
            "source ${HOME}/.config/raindrop.env && exec npx mcp",
        )
        self.assertEqual(stat.S_IMODE(self.edith_target.stat().st_mode), 0o600)

        backups = list((self.home / ".dotfiles-backup" / "hermes").glob("*/*-config.yaml"))
        self.assertEqual(len(backups), 2)
        for b in backups:
            self.assertEqual(stat.S_IMODE(b.stat().st_mode), 0o600)

        out = io.StringIO()
        with redirect_stdout(out):
            rc = m.run_check(self.home, self.source, None)
        self.assertEqual(rc, 0)

        out = io.StringIO()
        with redirect_stdout(out):
            rc = m.run_apply(self.home, self.source, None, dry_run=False)
        self.assertEqual(rc, 0)
        self.assertIn("[UNCHANGED] default:", out.getvalue())
        self.assertIn("[UNCHANGED] edith:", out.getvalue())

    def test_missing_target_fails_on_apply_and_reports_on_check(self):
        self.edith_target.unlink()
        out = io.StringIO()
        with redirect_stdout(out):
            rc = m.run_check(self.home, self.source, ["edith"])
        self.assertEqual(rc, 1)
        self.assertIn("[MISSING] edith:", out.getvalue())

        with self.assertRaises(m.HermesSyncError):
            m.run_apply(self.home, self.source, ["edith"], dry_run=False)

    def test_refuses_symlink_target(self):
        real_file = self.root / "elsewhere.yaml"
        real_file.write_text("gateway: {}\n", encoding="utf-8")
        self.default_target.unlink()
        self.default_target.symlink_to(real_file)

        with self.assertRaises(m.HermesSyncError):
            m.run_apply(self.home, self.source, ["default"], dry_run=True)

    def test_repo_templates_are_valid_yaml(self):
        profiles = m.discover_profiles(m.DEFAULT_SOURCE, None)
        names = {name for name, _ in profiles}
        self.assertIn("default", names)
        self.assertIn("edith", names)
        for _, path in profiles:
            data = m.load_yaml_mapping(path)
            self.assertIsInstance(data, dict)
            self.assertTrue(len(data) > 0)


if __name__ == "__main__":
    unittest.main()

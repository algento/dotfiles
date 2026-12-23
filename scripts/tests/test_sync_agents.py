"""Integration checks against isolated homes; never use real user configurations."""
import copy
import importlib.machinery
import importlib.util
import json
import os
from pathlib import Path
import stat
import tempfile
import unittest
from unittest.mock import patch

loader = importlib.machinery.SourceFileLoader('sync_agents', str(Path(__file__).resolve().parents[1] / 'sync-agents'))
spec = importlib.util.spec_from_loader(loader.name, loader)
m = importlib.util.module_from_spec(spec)
loader.exec_module(m)


class SyncTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix='sync-agents-test-')
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        # A space and a quote exercise shell quoting of the home variable.
        self.home = self.root / "home's space"
        self.home.mkdir()
        self.manifest = self.root / 'servers.json'
        self.sources = self.root / 'sources.json'
        self.data = {'schema_version': 1, 'servers': {
            'shared': {'transport': 'stdio', 'command': '/bin/bash', 'args': ['-c', 'true'],
                       'enabled': True, 'targets': list(m.TARGETS)}}}
        self.manifest.write_bytes(m.encode(self.data))
        self.sources.write_bytes(m.encode({'schema_version': 1, 'servers': {'shared': {'source': 'fixture'}}}))
        self.paths = {a: self.home / r for a, (r, _) in m.TARGETS.items()}
        for path in self.paths.values():
            path.parent.mkdir(parents=True, exist_ok=True)
        self.paths['codex'].write_text('# user header\nmodel = "keep" # comment\n\n[mcp_servers.private]\ncommand = "user-server" # private comment\n')
        self.paths['claude'].write_bytes(m.encode({'account': {'secret': 'DO-NOT-OUTPUT'}, 'projects': {'mine': True}, 'mcpServers': {'private': {'command': 'mine'}}}))
        self.paths['antigravity'].write_bytes(m.encode({'extra': [1, 2], 'mcpServers': {'private': {'url': 'https://example.invalid'}}}))
        self.sync = m.Sync(self.home, self.manifest, self.sources)

    def plan(self):
        return self.sync.build()[0]

    def apply(self):
        return self.sync.apply(self.plan())

    def test_preservation_idempotence_permissions_and_restore(self):
        originals = {a: p.read_bytes() for a, p in self.paths.items()}
        os.chmod(self.paths['codex'], 0o640)
        result = self.apply()
        self.assertEqual(set(result['changed_configs']), set(m.TARGETS))
        text = self.paths['codex'].read_text()
        self.assertIn('# user header', text)
        self.assertIn('model = "keep" # comment', text)
        self.assertIn('command = "user-server" # private comment', text)
        self.assertEqual(json.loads(self.paths['claude'].read_bytes())['account'], {'secret': 'DO-NOT-OUTPUT'})
        self.assertEqual(json.loads(self.paths['antigravity'].read_bytes())['extra'], [1, 2])
        after = {a: p.read_bytes() for a, p in self.paths.items()}
        self.assertEqual(self.apply(), {'status': 'unchanged'})
        self.assertEqual(after, {a: p.read_bytes() for a, p in self.paths.items()})
        self.assertNotIn('DO-NOT-OUTPUT', json.dumps(self.plan()))
        self.assertEqual(stat.S_IMODE(self.paths['codex'].stat().st_mode), 0o640)
        self.assertEqual(stat.S_IMODE(self.sync.directory.stat().st_mode), 0o700)
        for p in Path(result['backup']).iterdir():
            self.assertEqual(stat.S_IMODE(p.stat().st_mode), 0o600)
        self.sync.restore(result['backup'])
        self.assertEqual(originals, {a: p.read_bytes() for a, p in self.paths.items()})
        self.assertFalse(self.sync.state_path.exists())
        self.assertEqual(self.sync.restore(result['backup'])['status'], 'already-restored')

    def test_adoption_does_not_rewrite_files(self):
        self.apply()
        self.sync.state_path.unlink()
        before = {a: m.snapshot(p) for a, p in self.paths.items()}
        self.assertTrue(all(t['actions'][0]['action'] == 'adopt' for t in self.plan()['targets']))
        self.assertEqual(self.apply()['changed_configs'], [])
        self.assertEqual(before, {a: m.snapshot(p) for a, p in self.paths.items()})

    def test_check_is_read_only(self):
        before = {a: m.snapshot(p) for a, p in self.paths.items()}
        self.plan()
        self.assertFalse(self.sync.directory.exists())
        self.assertEqual(before, {a: m.snapshot(p) for a, p in self.paths.items()})

    def test_target_override_changes_only_antigravity_and_restores(self):
        self.apply()
        before = {a: p.read_bytes() for a, p in self.paths.items()}
        self.data['servers']['shared']['target_overrides'] = {
            'antigravity': {'command': '/bin/sh', 'args': ['-c', 'true']}}
        self.manifest.write_bytes(m.encode(self.data))
        result = self.apply()
        self.assertEqual(result['changed_configs'], ['antigravity'])
        for a in ('codex', 'claude'):
            self.assertEqual(before[a], self.paths[a].read_bytes())
        self.assertEqual(self.apply(), {'status': 'unchanged'})
        self.sync.restore(result['backup'])
        self.assertEqual(before, {a: p.read_bytes() for a, p in self.paths.items()})

    def test_target_override_validation(self):
        for overrides in ({'unknown': {'command': '/bin/sh', 'args': []}},
                          {'antigravity': {'command': '', 'args': []}},
                          {'antigravity': {'command': '/bin/sh', 'args': 'bad'}},
                          {'antigravity': {'command': '/bin/sh', 'args': [], 'env': {}}}):
            with self.subTest(overrides=overrides):
                self.data['servers']['shared']['target_overrides'] = overrides
                self.manifest.write_bytes(m.encode(self.data))
                with self.assertRaisesRegex(m.SyncError, 'invalid target override'):
                    self.plan()

    def test_stale_config_manifest_sources_state_and_link(self):
        for kind in ('config', 'manifest', 'sources', 'state', 'link'):
            with self.subTest(kind=kind):
                plan = self.plan()
                path = {'config': self.paths['claude'], 'manifest': self.manifest, 'sources': self.sources}.get(kind)
                if path:
                    raw = path.read_bytes()
                    path.write_bytes(raw + b'\n')
                elif kind == 'state':
                    self.sync.directory.mkdir(parents=True, mode=0o700, exist_ok=True)
                    self.sync.state_path.write_bytes(m.encode(self.sync.state()))
                else:
                    path = self.paths['claude']
                    raw = path.read_bytes()
                    other = self.root / 'other.json'
                    other.write_bytes(raw)
                    path.unlink()
                    path.symlink_to(other)
                with self.assertRaisesRegex(m.SyncError, 'stale'):
                    self.sync.apply(plan)
                if kind == 'state':
                    self.sync.state_path.unlink()
                elif kind == 'link':
                    path.unlink()
                    path.write_bytes(raw)
                else:
                    path.write_bytes(raw)

    def test_unmanaged_conflict_and_extra_fields(self):
        data = json.loads(self.paths['claude'].read_bytes())
        data['mcpServers']['shared'] = {'command': 'different', 'args': []}
        self.paths['claude'].write_bytes(m.encode(data))
        before = {a: p.read_bytes() for a, p in self.paths.items()}
        with self.assertRaisesRegex(m.SyncError, 'conflicting'):
            self.apply()
        self.assertEqual(before, {a: p.read_bytes() for a, p in self.paths.items()})
        data['mcpServers']['shared'] = {'command': '/bin/bash', 'args': ['-c', 'true'], 'env': {'TOKEN': 'SECRET'}}
        self.paths['claude'].write_bytes(m.encode(data))
        with self.assertRaisesRegex(m.SyncError, 'conflicting'):
            self.apply()
        self.assertNotIn('SECRET', json.dumps(self.plan()))

    def test_managed_change_remove_and_user_edit_conflict(self):
        self.apply()
        self.data['servers']['shared']['args'] = ['-c', 'echo new']
        self.manifest.write_bytes(m.encode(self.data))
        self.assertTrue(all(t['actions'][0]['action'] == 'change' for t in self.plan()['targets']))
        self.apply()
        data = json.loads(self.paths['claude'].read_bytes())
        data['mcpServers']['shared']['args'] = ['user-edit']
        self.paths['claude'].write_bytes(m.encode(data))
        self.data['servers']['shared']['enabled'] = False
        self.manifest.write_bytes(m.encode(self.data))
        with self.assertRaisesRegex(m.SyncError, 'conflicting'):
            self.apply()
        data['mcpServers']['shared']['args'] = ['-c', 'echo new']
        self.paths['claude'].write_bytes(m.encode(data))
        self.apply()
        for a, p in self.paths.items():
            parsed = m.parse(p.read_bytes(), a)
            self.assertNotIn('shared', parsed[m.TARGETS[a][1]])
            self.assertIn('private', parsed[m.TARGETS[a][1]])

    def test_symlinks_preserved(self):
        path = self.paths['codex']
        target = self.root / 'config.toml'
        path.rename(target)
        path.symlink_to(target)
        result = self.apply()
        self.assertTrue(path.is_symlink())
        self.assertIn('[mcp_servers.shared]', target.read_text())
        self.sync.restore(result['backup'])
        self.assertTrue(path.is_symlink())
        self.assertNotIn('[mcp_servers.shared]', target.read_text())

    def test_partial_failure_recovery(self):
        originals = {a: p.read_bytes() for a, p in self.paths.items()}
        real_write = m.atomic_write
        def fail_claude(path, *args):
            if path == self.paths['claude'].resolve():
                raise OSError('injected failure')
            return real_write(path, *args)
        with patch.object(m, 'atomic_write', side_effect=fail_claude):
            with self.assertRaisesRegex(m.SyncError, 'partial apply'):
                self.apply()
        with self.assertRaisesRegex(m.SyncError, 'unfinished'):
            self.plan()
        backup = next((self.sync.directory / 'backups').iterdir())
        self.assertEqual(list(self.sync.state()['managed']['codex']), ['shared'])
        self.sync.restore(backup)
        self.assertEqual(originals, {a: p.read_bytes() for a, p in self.paths.items()})
        self.apply()

    def test_corrupt_state_invalid_config_and_schema(self):
        self.apply()
        self.sync.state_path.write_text('{broken')
        with self.assertRaises(m.SyncError):
            self.plan()
        self.sync.state_path.unlink()
        self.paths['codex'].write_text('[broken')
        with self.assertRaises(m.SyncError):
            self.plan()
        self.data['servers']['shared']['transport'] = 'http'
        self.manifest.write_bytes(m.encode(self.data))
        with self.assertRaisesRegex(m.SyncError, 'unsupported'):
            self.plan()

    def test_restore_refuses_drift_and_corrupt_backup(self):
        result = self.apply()
        path = self.paths['claude']
        original = path.read_bytes()
        path.write_bytes(original + b'\n')
        with self.assertRaisesRegex(m.SyncError, 'changed since backup'):
            self.sync.restore(result['backup'])
        path.write_bytes(original)
        (Path(result['backup']) / 'claude.before').write_bytes(b'{}')
        with self.assertRaisesRegex(m.SyncError, 'backup content hash'):
            self.sync.restore(result['backup'])
        self.assertEqual(path.read_bytes(), original)

    def test_missing_auth_and_shell_quoting(self):
        server = self.data['servers']['shared']
        server['command'] = 'bash'
        server['args'] = ['-c', 'source ${HOME}/auth.env && true']
        server['auth_file'] = '${HOME}/auth.env'
        self.manifest.write_bytes(m.encode(self.data))
        plan = self.plan()
        self.assertIn("'", plan['targets'][0]['managed']['shared']['args'][1])
        with self.assertRaisesRegex(m.SyncError, 'missing prerequisite'):
            self.sync.apply(plan)
        auth = self.home / 'auth.env'
        auth.write_text('TOKEN=DO-NOT-READ')
        os.chmod(auth, 0o644)
        with self.assertRaisesRegex(m.SyncError, 'non-private'):
            self.apply()
        os.chmod(auth, 0o600)
        self.apply()

    def test_target_removal_and_manifest_removal(self):
        self.apply()
        self.data['servers']['shared']['targets'].remove('claude')
        self.manifest.write_bytes(m.encode(self.data))
        self.apply()
        self.assertNotIn('shared', json.loads(self.paths['claude'].read_bytes())['mcpServers'])
        self.data['servers'] = {}
        self.manifest.write_bytes(m.encode(self.data))
        self.apply()
        self.assertTrue(all(not x for x in self.sync.state()['managed'].values()))

    def test_lock_contention_and_private_state(self):
        with self.sync.lock():
            with self.assertRaisesRegex(m.SyncError, 'another'):
                self.apply()
        os.chmod(self.sync.directory, 0o755)
        with self.assertRaisesRegex(m.SyncError, 'private directory'):
            self.apply()

    def test_duplicate_keys_empty_json_and_invalid_server_shape(self):
        for raw in (b'{"mcpServers": {}, "mcpServers": {}}', b'', b'{"mcpServers":{"shared":"bad"}}'):
            with self.subTest(raw=raw):
                self.paths['claude'].write_bytes(raw)
                with self.assertRaises(m.SyncError):
                    self.plan()

    def test_missing_configuration_and_parent_preflight(self):
        self.paths['claude'].unlink()
        result = self.apply()
        self.assertIn('shared', json.loads(self.paths['claude'].read_bytes())['mcpServers'])
        self.sync.restore(result['backup'])
        self.assertFalse(self.paths['claude'].exists())
        self.paths['codex'].unlink()
        self.paths['codex'].parent.rmdir()
        before = self.paths['antigravity'].read_bytes()
        with self.assertRaisesRegex(m.SyncError, 'missing config parent'):
            self.apply()
        self.assertEqual(before, self.paths['antigravity'].read_bytes())

    def test_link_detachment_is_reported(self):
        with patch.dict(m.MANAGED_LINKS, {'codex': self.paths['codex']}):
            self.assertEqual(self.plan()['targets'][0]['link_status'], 'unlinked')
            original = self.root / 'managed.toml'
            self.paths['codex'].rename(original)
            self.paths['codex'].symlink_to(original)
            with patch.dict(m.MANAGED_LINKS, {'codex': original}):
                self.assertEqual(self.plan()['targets'][0]['link_status'], 'managed-link')

    def test_restore_interruption_can_be_retried(self):
        originals = {a: p.read_bytes() for a, p in self.paths.items()}
        result = self.apply()
        real_write = m.atomic_write
        def fail_claude(path, *args):
            if path == self.paths['claude'].resolve():
                raise OSError('injected restore failure')
            return real_write(path, *args)
        with patch.object(m, 'atomic_write', side_effect=fail_claude):
            with self.assertRaises(OSError):
                self.sync.restore(result['backup'])
        with self.assertRaisesRegex(m.SyncError, 'unfinished'):
            self.plan()
        self.sync.restore(result['backup'])
        self.assertEqual(originals, {a: p.read_bytes() for a, p in self.paths.items()})


class SkillSyncTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix='sync-skills-test-')
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.home = self.root / "home"
        self.home.mkdir()
        self.manifest = self.root / 'servers.json'
        self.sources = self.root / 'sources.json'
        data = {'schema_version': 1, 'servers': {
            'shared': {'transport': 'stdio', 'command': '/bin/bash', 'args': ['-c', 'true'],
                       'enabled': True, 'targets': list(m.TARGETS)}}}
        self.manifest.write_bytes(m.encode(data))
        self.sources.write_bytes(m.encode({'schema_version': 1, 'servers': {'shared': {'source': 'fixture'}}}))
        for a, (r, _) in m.TARGETS.items():
            p = self.home / r
            p.parent.mkdir(parents=True, exist_ok=True)
            if a == 'codex':
                p.write_text('[mcp_servers.shared]\ncommand = "/bin/bash"\nargs = ["-c", "true"]\n')
            else:
                p.write_bytes(m.encode({'mcpServers': {'shared': {'command': '/bin/bash', 'args': ['-c', 'true']}}}))
        self.skills_dir = self.home / '.agents/skills'
        self.skills_dir.mkdir(parents=True)
        self.claude_skills = self.home / '.claude/skills'
        self.claude_skills.mkdir(parents=True)
        self.sync = m.Sync(self.home, self.manifest, self.sources)

    def plan(self):
        return self.sync.build()[0]

    def apply(self):
        return self.sync.apply(self.plan())

    def test_skill_adopt_and_idempotence(self):
        (self.skills_dir / 'skill-a').mkdir()
        (self.claude_skills / 'skill-a').symlink_to('../../.agents/skills/skill-a')

        plan = self.plan()
        self.assertIn('skills', plan)
        self.assertEqual(plan['skills']['actions'], [{'skill': 'skill-a', 'action': 'adopt'}])
        self.assertFalse(plan['skills']['changed'])

        result = self.apply()
        self.assertEqual(result.get('status'), 'applied')

        plan2 = self.plan()
        self.assertEqual(plan2['skills']['actions'], [{'skill': 'skill-a', 'action': 'equal'}])
        self.assertEqual(self.apply(), {'status': 'unchanged'})

    def test_skill_add_and_remove(self):
        (self.skills_dir / 'skill-a').mkdir()
        plan = self.plan()
        self.assertEqual(plan['skills']['actions'], [{'skill': 'skill-a', 'action': 'add'}])
        self.assertTrue(plan['skills']['changed'])

        result = self.apply()
        self.assertEqual(result.get('changed_skills'), ['skill-a'])
        link = self.claude_skills / 'skill-a'
        self.assertTrue(link.is_symlink())
        self.assertEqual(os.readlink(link), '../../.agents/skills/skill-a')

        (self.skills_dir / 'skill-a').rmdir()
        plan2 = self.plan()
        self.assertEqual(plan2['skills']['actions'], [{'skill': 'skill-a', 'action': 'remove'}])

        result2 = self.apply()
        self.assertEqual(result2.get('changed_skills'), ['skill-a'])
        self.assertFalse(link.exists())
        self.assertFalse(link.is_symlink())

    def test_skill_conflict_on_dir_or_wrong_target(self):
        (self.skills_dir / 'skill-a').mkdir()
        (self.claude_skills / 'skill-a').mkdir()
        plan = self.plan()
        self.assertEqual(plan['skills']['actions'], [{'skill': 'skill-a', 'action': 'conflict'}])
        with self.assertRaisesRegex(m.SyncError, 'conflicting skill configuration'):
            self.apply()

        (self.claude_skills / 'skill-a').rmdir()
        (self.claude_skills / 'skill-a').symlink_to('/other/path')
        plan = self.plan()
        self.assertEqual(plan['skills']['actions'], [{'skill': 'skill-a', 'action': 'conflict'}])
        with self.assertRaisesRegex(m.SyncError, 'conflicting skill configuration'):
            self.apply()

    def test_skill_unmanaged_preservation(self):
        (self.skills_dir / 'skill-a').mkdir()
        (self.claude_skills / 'synced').mkdir()
        (self.claude_skills / 'custom-skill').write_text('content')

        plan = self.plan()
        self.assertEqual(plan['skills']['unmanaged'], ['custom-skill', 'synced'])
        self.apply()

        self.assertTrue((self.claude_skills / 'synced').is_dir())
        self.assertTrue((self.claude_skills / 'custom-skill').is_file())

    def test_skill_restore(self):
        (self.skills_dir / 'skill-a').mkdir()
        result = self.apply()
        link = self.claude_skills / 'skill-a'
        self.assertTrue(link.is_symlink())

        self.sync.restore(result['backup'])
        self.assertFalse(link.exists())
        self.assertFalse(link.is_symlink())


class SettingsSyncTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix='sync-settings-test-')
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.home = self.root / 'home'
        self.home.mkdir()
        self.manifest = self.root / 'servers.json'
        self.sources = self.root / 'sources.json'
        self.settings_manifest = self.root / 'settings.json'
        self.manifest.write_bytes(m.encode({'schema_version': 1, 'servers': {
            'shared': {'transport': 'stdio', 'command': '/bin/bash', 'args': ['-c', 'true'],
                       'enabled': True, 'targets': list(m.TARGETS)}}}))
        self.sources.write_bytes(m.encode({'schema_version': 1, 'servers': {'shared': {'source': 'fixture'}}}))
        self.settings_data = {
            'schema_version': 1,
            'targets': {
                'codex': {
                    'keys': {
                        'personality': 'pragmatic',
                        'model': 'gpt-6.1-sol',
                        'features': {'hooks': True, 'memories': True},
                        'desktop': {
                            'appearanceTheme': 'light',
                            'appearanceLightChromeTheme': {
                                'accent': '#8839ef',
                                'fonts': {'code': '"JetBrainsMono Nerd Font Mono"'}},
                        },
                    },
                    'tables': {
                        'plugins': {
                            'github@openai-curated': {'enabled': True},
                            'pyright-lsp@claude-plugins-official': {'enabled': True},
                        }
                    },
                },
                'claude': {
                    'keys': {
                        'model': 'sonnet',
                        'effortLevel': 'medium',
                        'enableWorkflows': True,
                    },
                    'tables': {
                        'permissions': {'defaultMode': 'auto'},
                        'enabledPlugins': {'pyright-lsp@claude-plugins-official': True},
                        'skillOverrides': {'understand': 'off'},
                    },
                },
            },
        }
        self.settings_manifest.write_bytes(m.encode(self.settings_data))
        for a, (r, _) in m.TARGETS.items():
            p = self.home / r
            p.parent.mkdir(parents=True, exist_ok=True)
            if a == 'codex':
                p.write_text(
                    '# local codex header\n'
                    '[projects."/Users/local/tmp"]\n'
                    'trust_level = "trusted"\n\n'
                    '[plugins."codex-app-tools@openai-bundled"]\n'
                    'enabled = true\n\n'
                    '[hooks.state."/Users/local/.codex/hooks.json:session_start:0:0"]\n'
                    'trusted_hash = "sha256:local"\n\n'
                    '[mcp_servers.shared]\n'
                    'command = "/bin/bash"\n'
                    'args = ["-c", "true"]\n'
                )
            else:
                p.write_bytes(m.encode({'mcpServers': {'shared': {'command': '/bin/bash', 'args': ['-c', 'true']}}}))
        self.claude_settings = self.home / '.claude/settings.json'
        self.claude_settings.parent.mkdir(parents=True, exist_ok=True)
        self.claude_settings.write_bytes(m.encode({
            'permissions': {'allow': ['Read']},
            'autoMode': {'environment': ['private-local-only']},
            'hooks': {'SessionStart': [{'matcher': '*', 'hooks': []}]},
            'enabledPlugins': {'local-only@custom': True},
        }))
        self.sync = m.Sync(self.home, self.manifest, self.sources, settings_manifest=self.settings_manifest)

    def plan(self):
        return self.sync.build()[0]

    def apply(self):
        return self.sync.apply(self.plan())

    def test_mcp_only_applies_with_unrelated_settings_conflict(self):
        self.apply()
        codex_path = self.home / '.codex/config.toml'
        current = m.parse(codex_path.read_bytes(), 'codex')
        current['model'] = 'local-model'
        codex_path.write_text(m.tomlkit.dumps(current))

        definitions = json.loads(self.manifest.read_bytes())
        definitions['servers']['shared']['args'] = ['-c', 'printf ok']
        self.manifest.write_bytes(m.encode(definitions))
        before = self.sync.state()

        scoped = m.Sync(
            self.home, self.manifest, self.sources, settings_manifest=self.settings_manifest, mcp_only=True,
        )
        plan = scoped.build()[0]
        self.assertNotIn('settings', plan)
        self.assertNotIn('skills', plan)
        with self.assertRaisesRegex(m.SyncError, 'stale or modified'):
            self.sync.apply(plan)
        scoped.apply(plan)

        updated = m.parse(codex_path.read_bytes(), 'codex')
        self.assertEqual(updated['model'], 'local-model')
        self.assertEqual(list(updated['mcp_servers']['shared']['args']), ['-c', 'printf ok'])
        self.assertEqual(scoped.state()['managed_settings'], before['managed_settings'])
        self.assertEqual(scoped.state()['managed_skills'], before['managed_skills'])

    def test_settings_add_change_remove_preserve_and_restore(self):
        codex_path = self.home / '.codex/config.toml'
        orig_codex = codex_path.read_bytes()
        orig_claude = self.claude_settings.read_bytes()

        result = self.apply()
        self.assertEqual(result['status'], 'applied')
        self.assertEqual(set(result['changed_settings']), {'codex', 'claude'})
        self.assertEqual(self.apply(), {'status': 'unchanged'})

        codex_text = codex_path.read_text()
        self.assertIn('# local codex header', codex_text)
        parsed_codex = m.unwrap_value(m.parse(codex_path.read_bytes(), 'codex'))
        self.assertEqual(parsed_codex['personality'], 'pragmatic')
        self.assertEqual(parsed_codex['desktop']['appearanceLightChromeTheme']['fonts']['code'],
                         '"JetBrainsMono Nerd Font Mono"')
        self.assertEqual(parsed_codex['plugins']['github@openai-curated'], {'enabled': True})
        self.assertEqual(parsed_codex['plugins']['codex-app-tools@openai-bundled'], {'enabled': True})
        self.assertIn('/Users/local/tmp', parsed_codex['projects'])
        self.assertIn('/Users/local/.codex/hooks.json:session_start:0:0', parsed_codex['hooks']['state'])

        parsed_claude = json.loads(self.claude_settings.read_bytes())
        self.assertEqual(parsed_claude['model'], 'sonnet')
        self.assertEqual(parsed_claude['permissions'], {'allow': ['Read'], 'defaultMode': 'auto'})
        self.assertEqual(parsed_claude['enabledPlugins'], {
            'local-only@custom': True, 'pyright-lsp@claude-plugins-official': True})
        self.assertEqual(parsed_claude['autoMode'], {'environment': ['private-local-only']})
        self.assertIn('SessionStart', parsed_claude['hooks'])

        # Modify one key and remove one table entry per agent.
        self.settings_data['targets']['codex']['keys']['model'] = 'gpt-6.2'
        del self.settings_data['targets']['codex']['tables']['plugins']['github@openai-curated']
        self.settings_data['targets']['claude']['keys']['effortLevel'] = 'high'
        del self.settings_data['targets']['claude']['tables']['skillOverrides']['understand']
        self.settings_manifest.write_bytes(m.encode(self.settings_data))

        result2 = self.apply()
        self.assertEqual(set(result2['changed_settings']), {'codex', 'claude'})
        parsed_codex2 = m.unwrap_value(m.parse(codex_path.read_bytes(), 'codex'))
        self.assertEqual(parsed_codex2['model'], 'gpt-6.2')
        self.assertNotIn('github@openai-curated', parsed_codex2['plugins'])
        self.assertIn('codex-app-tools@openai-bundled', parsed_codex2['plugins'])
        parsed_claude2 = json.loads(self.claude_settings.read_bytes())
        self.assertEqual(parsed_claude2['effortLevel'], 'high')
        self.assertNotIn('skillOverrides', parsed_claude2)
        self.assertEqual(parsed_claude2['autoMode'], {'environment': ['private-local-only']})

        self.sync.restore(result2['backup'])
        self.sync.restore(result['backup'])
        self.assertEqual(codex_path.read_bytes(), orig_codex)
        self.assertEqual(self.claude_settings.read_bytes(), orig_claude)

    def test_settings_adopt_without_rewrite(self):
        self.apply()
        self.sync.state_path.unlink()
        codex_path = self.home / '.codex/config.toml'
        before_codex = m.snapshot(codex_path)
        before_claude = m.snapshot(self.claude_settings)

        plan = self.plan()
        for st in plan['settings']['targets']:
            self.assertFalse(st['changed'])
            self.assertTrue(all(x['action'] == 'adopt' for x in st['actions']))
        res = self.apply()
        self.assertEqual(res['changed_configs'], [])
        self.assertNotIn('changed_settings', res)
        self.assertEqual(m.snapshot(codex_path), before_codex)
        self.assertEqual(m.snapshot(self.claude_settings), before_claude)
        self.assertEqual(self.apply(), {'status': 'unchanged'})

    def test_settings_conflict_and_bool_int_distinction(self):
        data = json.loads(self.claude_settings.read_bytes())
        data['model'] = 'opus'
        data['enableWorkflows'] = 1
        self.claude_settings.write_bytes(m.encode(data))
        plan = self.plan()
        claude_actions = {x['key']: x['action'] for x in plan['settings']['targets'][1]['actions']}
        self.assertEqual(claude_actions['model'], 'conflict')
        self.assertEqual(claude_actions['enableWorkflows'], 'conflict')
        with self.assertRaisesRegex(m.SyncError, 'conflicting settings'):
            self.apply()

        del data['model']
        del data['enableWorkflows']
        self.claude_settings.write_bytes(m.encode(data))
        self.apply()

        # User edits a managed key locally; subsequent manifest change must conflict.
        edited = json.loads(self.claude_settings.read_bytes())
        edited['model'] = 'haiku'
        self.claude_settings.write_bytes(m.encode(edited))
        self.settings_data['targets']['claude']['keys']['model'] = 'opus'
        self.settings_manifest.write_bytes(m.encode(self.settings_data))
        with self.assertRaisesRegex(m.SyncError, 'conflicting settings'):
            self.apply()

    def test_settings_manifest_validation(self):
        bad_cases = [
            ({'schema_version': 1, 'targets': {'codex': {'keys': {'mcp_servers': {}}}}}, 'reserved settings key'),
            ({'schema_version': 1, 'targets': {'claude': {'tables': {'mcpServers': {'a': 1}}}}}, 'reserved settings key'),
            ({'schema_version': 1, 'targets': {'claude': {'keys': {'permissions': {}}, 'tables': {'permissions': {'a': 1}}}}}, 'overlapping'),
            ({'schema_version': 1, 'targets': {'unknown': {'keys': {}}}}, 'unsupported settings target'),
        ]
        for payload, pattern in bad_cases:
            with self.subTest(pattern=pattern):
                self.settings_manifest.write_bytes(m.encode(payload))
                with self.assertRaisesRegex(m.SyncError, pattern):
                    self.plan()

    def test_settings_partial_failure_recovery(self):
        codex_path = self.home / '.codex/config.toml'
        orig_codex = codex_path.read_bytes()
        orig_claude = self.claude_settings.read_bytes()
        real_write = m.atomic_write

        def fail_claude_settings(path, *args):
            if path == self.claude_settings.resolve():
                raise OSError('injected settings failure')
            return real_write(path, *args)

        with patch.object(m, 'atomic_write', side_effect=fail_claude_settings):
            with self.assertRaisesRegex(m.SyncError, 'partial apply'):
                self.apply()
        with self.assertRaisesRegex(m.SyncError, 'unfinished'):
            self.plan()
        backup = next((self.sync.directory / 'backups').iterdir())
        self.sync.restore(backup)
        self.assertEqual(codex_path.read_bytes(), orig_codex)
        self.assertEqual(self.claude_settings.read_bytes(), orig_claude)
        self.apply()


if __name__ == '__main__':
    unittest.main()

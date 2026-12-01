import importlib.util
import json
import os
import pathlib
import tempfile
import unittest

MODULE = pathlib.Path(__file__).resolve().parent.parent / 'home' / 'zerohidz' / '.config' / 'tmux' / 'codex-transcript.py'


def load_module():
    spec = importlib.util.spec_from_file_location('codex_transcript', MODULE)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def event(payload):
    return json.dumps({'type': 'event_msg', 'payload': payload})


class Render(unittest.TestCase):
    def setUp(self):
        self.mod = load_module()

    def render(self, lines):
        with tempfile.TemporaryDirectory() as td:
            src = os.path.join(td, 'rollout-x.jsonl')
            out = os.path.join(td, 'out.md')
            with open(src, 'w') as fh:
                fh.write('\n'.join(lines) + '\n')
            self.mod.render(src, out)
            return open(out).read()

    def base(self):
        return [
            json.dumps({'type': 'session_meta', 'payload': {
                'session_id': '01a1d4d2-f284-7330-acca-bf4203dedb0e',
                'timestamp': '2026-11-13T12:12:36.872Z', 'cwd': '/tmp', 'cli_version': '0.169.0'}}),
            event({'type': 'task_started'}),
            event({'type': 'item_completed', 'item': {'type': 'UserMessage', 'content': [{'type': 'text', 'text': 'merhaba'}]}}),
            event({'type': 'item_completed', 'item': {'type': 'Reasoning', 'content': [{'type': 'text', 'text': 'GIZLI'}]}}),
            event({'type': 'item_completed', 'item': {'type': 'AgentMessage', 'content': [{'type': 'Text', 'text': 'selam'}]}}),
            event({'type': 'task_complete', 'completed_at': 1794572203, 'duration_ms': 207258}),
        ]

    def test_core_items_rendered(self):
        out = self.render(self.base())
        self.assertIn('**Kullanıcı**', out)
        self.assertIn('merhaba', out)
        self.assertIn('**Ajan**', out)
        self.assertIn('selam', out)
        self.assertNotIn('GIZLI', out)
        self.assertIn('turn bitti', out)
        self.assertIn('01a1d4d2-f284-7330-acca-bf4203dedb0e', out)

    def test_noise_user_messages_dropped(self):
        lines = self.base()
        noise = event({'type': 'item_completed', 'item': {'type': 'UserMessage', 'content': [
            {'type': 'text', 'text': '<environment_context>\n<cwd>/x</cwd>\n</environment_context>'}]}})
        hook = event({'type': 'item_completed', 'item': {'type': 'UserMessage', 'content': [
            {'type': 'text', 'text': '<hook_prompt hook_run_id="s">retro</hook_prompt>'}]}})
        mixed = event({'type': 'item_completed', 'item': {'type': 'UserMessage', 'content': [
            {'type': 'text', 'text': '<environment_context><cwd>/x</cwd></environment_context>\ngerçek soru'}]}})
        out = self.render(lines[:2] + [noise, hook, mixed] + lines[2:])
        self.assertNotIn('retro', out)
        self.assertNotIn('<cwd>', out)
        self.assertIn('gerçek soru', out)

    def test_tool_lines_are_single_line(self):
        lines = self.base() + [
            event({'type': 'item_completed', 'item': {'type': 'CommandExecution',
                   'command': ['/bin/zsh', '-lc', 'rg -n\nfoo  bar\nbaz'], 'cwd': 'file:///tmp', 'status': 'completed'}}),
            event({'type': 'item_completed', 'item': {'type': 'FileChange',
                   'changes': {'/tmp/a.py': {'type': 'update'}}}}),
            event({'type': 'item_completed', 'item': {'type': 'ContextCompaction'}}),
        ]
        out = self.render(lines)
        tool = [l for l in out.splitlines() if l.lstrip().startswith('$ /bin/zsh')]
        self.assertEqual(len(tool), 1)
        self.assertIn('[completed]', tool[0])
        self.assertIn('rg -n foo bar baz', tool[0])
        self.assertIn('✎', out)
        self.assertIn('sıkıştırıldı', out)


class Resolve(unittest.TestCase):
    def setUp(self):
        self.mod = load_module()

    def test_interactive_detection_rejects_subcommands(self):
        rows = 'S 111 111 /opt/bin/codex exec --sandbox read-only x'
        self.assertIsNone(self.mod.codex_pid_from_ps_rows(rows))
        rows = 'S 111 111 /opt/bin/codex resume --last'
        self.assertIsNone(self.mod.codex_pid_from_ps_rows(rows))
        rows = 'S 111 111 /opt/bin/codex --profile tubitak'
        self.assertEqual(self.mod.codex_pid_from_ps_rows(rows), 111)
        rows = 'T 111 111 /opt/bin/codex'
        self.assertIsNone(self.mod.codex_pid_from_ps_rows(rows))
        rows = 'S 111 111 /opt/bin/node /opt/lib/codex/bin/codex.js --profile x'
        self.assertEqual(self.mod.codex_pid_from_ps_rows(rows), 111)
        rows = 'S 111 111 /opt/bin/node /opt/lib/claude/cli.js'
        self.assertIsNone(self.mod.codex_pid_from_ps_rows(rows))


if __name__ == '__main__':
    unittest.main()

"""Exercise discovery rejection and transparent forwarding with a legacy child."""
import json
from pathlib import Path
import subprocess
import sys
import unittest

PROXY = Path(__file__).resolve().parents[1] / 'mcp-legacy-stdio'
CHILD = '''import sys,json
initialized=False
for raw in sys.stdin:
 m=json.loads(raw)
 if not initialized and m.get('method')!='initialize': sys.exit(7)
 if m.get('method')=='initialize': initialized=True
 print(json.dumps({'jsonrpc':'2.0','id':m.get('id'),'result':m}),flush=True)
'''


class LegacyProxyTests(unittest.TestCase):
    def test_probe_then_initialize_and_forward(self):
        requests = [
            {'jsonrpc': '2.0', 'id': 'discover-1', 'method': 'server/discover', 'params': {}},
            {'jsonrpc': '2.0', 'id': 2, 'method': 'initialize', 'params': {'protocolVersion': '2024-11-05'}},
            {'jsonrpc': '2.0', 'id': 3, 'method': 'tools/list', 'params': {}},
            {'jsonrpc': '2.0', 'id': 4, 'method': 'server/discover', 'params': {}},
        ]
        result = subprocess.run([sys.executable, str(PROXY), sys.executable, '-c', CHILD],
                                input=''.join(json.dumps(x)+'\n' for x in requests),
                                capture_output=True, text=True, timeout=5)
        self.assertEqual(result.returncode, 0, result.stderr)
        responses = [json.loads(x) for x in result.stdout.splitlines()]
        self.assertEqual(responses[0]['id'], 'discover-1')
        self.assertEqual(responses[0]['error']['code'], -32601)
        self.assertEqual([x['result'] for x in responses[1:]], requests[1:])

    def test_child_exit_propagates_without_waiting_for_client_eof(self):
        p = subprocess.Popen([sys.executable, str(PROXY), sys.executable, '-c', 'raise SystemExit(7)'],
                             stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        try:
            self.assertEqual(p.wait(timeout=5), 7)
        finally:
            p.stdin.close(); p.stdout.close(); p.stderr.close()


if __name__ == '__main__':
    unittest.main()

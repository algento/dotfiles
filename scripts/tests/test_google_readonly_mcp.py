"""Exercise the tools with simulated Google API pages and no account data."""
from contextlib import nullcontext
from pathlib import Path
import runpy
import unittest
from unittest.mock import patch

MODULE = runpy.run_path(str(
    Path(__file__).resolve().parents[2]
    / "platform-configs/macos/agents/.agents/mcp/google-readonly.py"
))
SCRIPT = MODULE["register_drive"].__globals__


class ToolRegistry(dict):
    def tool(self):
        def register(function):
            self[function.__name__] = function
            return function
        return register


class GoogleReadonlyTests(unittest.TestCase):
    def setUp(self):
        self.tools = ToolRegistry()
        self.session = object()

        def open_session():
            return nullcontext(self.session)

        MODULE["register_drive"](self.tools, open_session)
        MODULE["register_notebook"](self.tools, open_session)

    def test_drive_filters_escape_quotes_and_preserve_pagination(self):
        with patch.dict(SCRIPT, {"read_page": self.capture_request}):
            _, params = self.tools["search_drive_files"](
                name="O'Reilly" + chr(92), mime_type="text/plain", page_token="next",
            )
        self.assertEqual(
            params["q"], r"trashed = false and name contains 'O\'Reilly\\' and mimeType = 'text/plain'",
        )
        self.assertEqual(params["pageToken"], "next")
        self.assertIn("webViewLink", params["fields"])

    def test_notebook_search_follows_pages_and_returns_canonical_link(self):
        tokens = []

        def page(session, url, params):
            tokens.append(params.get("pageToken"))
            if len(tokens) == 1:
                return {"notebooks": [{"name": "notebooks/a", "displayName": "Other"}], "nextPageToken": "next"}
            return {"notebooks": [{"name": "notebooks/b", "displayName": "CME296 Lec 08"}]}

        with patch.dict(SCRIPT, {"read_page": page}):
            result = self.tools["find_notebooks"]("cme296 lec")
        self.assertEqual(tokens, [None, "next"])
        self.assertEqual(result["notebooks"][0]["url"], "https://notebook.google.com/notebook/b")
        self.assertFalse(result["truncated"])

    def test_sources_accept_notebook_link_and_reject_other_hosts(self):
        with patch.dict(SCRIPT, {"read_page": self.capture_request}):
            url, params = self.tools["list_notebook_sources"]("https://notebook.google.com/notebook/b")
            with self.assertRaises(ValueError):
                self.tools["list_notebook_sources"]("https://example.org/notebook/b")
        self.assertEqual(url, MODULE["NOTEBOOKS"] + "/b/sources")
        self.assertIn("originalUrl", params["fields"])
        self.assertNotIn("textContent", params["fields"])

    def capture_request(self, session, url, params):
        self.assertIs(session, self.session)
        return url, params

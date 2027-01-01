"""Exercise the tools with simulated Google API pages and no account data."""
from contextlib import nullcontext
from pathlib import Path
import runpy
import unittest
from tempfile import TemporaryDirectory
from unittest.mock import patch

MODULE = runpy.run_path(str(
    Path(__file__).resolve().parents[2]
    / "platform-configs/common/agents/.agents/mcp/google-readonly.py"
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

        directory = self.enterContext(TemporaryDirectory())
        self.download_dir = Path(directory) / "downloads"
        MODULE["register_drive"](self.tools, open_session)
        MODULE["register_drive_content"](self.tools, open_session, self.download_dir)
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

    def test_drive_document_exports_text_and_paginates_by_character(self):
        def response(session, url, params, **kwargs):
            self.assertIs(session, self.session)
            self.assertEqual(url, MODULE["DRIVE_FILES"] + "/document-1/export")
            self.assertEqual(params, {"mimeType": "text/plain"})
            return nullcontext(type("Reply", (), {"content": "강의 자료".encode("utf-8")})())

        with patch.dict(SCRIPT, {"google_get": response}):
            result = self.tools["read_drive_document"]("document-1", limit=2)
            self.assertEqual(result["text"], "강의")
            self.assertEqual(result["next_offset"], 2)
            result = self.tools["read_drive_document"]("document-1", offset=2)
        self.assertEqual(result["text"], " 자료")
        self.assertIsNone(result["next_offset"])

    def test_content_tools_reject_urls(self):
        for name in ("read_drive_document", "download_drive_file"):
            with self.subTest(name=name), self.assertRaisesRegex(ValueError, "file ID"):
                self.tools[name]("https://example.org/file")

    def test_drive_download_uses_private_directory_and_counts_bytes(self):
        result = self.download_fixture()
        path = Path(result["path"])
        self.assertEqual(path.parent, self.download_dir)
        self.assertEqual(path.suffix, ".pdf")
        self.assertEqual(path.read_bytes(), b"test-pdf")
        self.assertEqual(path.stat().st_mode & 0o777, 0o600)
        self.assertEqual(result["size_bytes"], 8)

    def test_drive_removes_partial_download_above_limit(self):
        with patch.dict(SCRIPT, {"MAX_DOWNLOAD_BYTES": 5}):
            with self.assertRaisesRegex(ValueError, "download limit"):
                self.download_fixture()
        self.assertEqual(list(self.download_dir.iterdir()), [])

    def download_fixture(self):
        def metadata(session, url, params):
            self.assertEqual(url, MODULE["DRIVE_FILES"] + "/file-1")
            return {"name": "../../lecture.pdf", "mimeType": "application/pdf"}

        def response(session, url, params, *, stream):
            self.assertEqual(params["alt"], "media")
            self.assertTrue(stream)
            return nullcontext(object())

        with patch.dict(SCRIPT, {
            "read_page": metadata,
            "google_get": response,
            "drive_chunks": lambda response: iter((b"test", b"-pdf")),
        }):
            return self.tools["download_drive_file"]("file-1")

    def capture_request(self, session, url, params):
        self.assertIs(session, self.session)
        return url, params

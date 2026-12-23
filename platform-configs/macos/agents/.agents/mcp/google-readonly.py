# /// script
# requires-python = ">=3.11"
# dependencies = ["mcp==2.3.0", "google-auth-oauthlib==1.6.0"]
# ///
"""Read Google Drive files and Gemini Notebook metadata over local stdio MCP."""
import argparse
from pathlib import Path
import re
import stat
from tempfile import NamedTemporaryFile
from typing import Annotated

from mcp.server.mcpserver import MCPServer
from pydantic import Field

SCOPES = {
    "google-drive": "https://www.googleapis.com/auth/drive.metadata.readonly",
    "google-drive-content": "https://www.googleapis.com/auth/drive.readonly",
    "gemini-notebook": "https://www.googleapis.com/auth/notebook.readonly",
}
DRIVE_FILES = "https://www.googleapis.com/drive/v3/files"
NOTEBOOKS = "https://notebook.googleapis.com/v1/notebooks"
PageSize = Annotated[int, Field(ge=1, le=100)]
TextOffset = Annotated[int, Field(ge=0)]
TextLimit = Annotated[int, Field(ge=1, le=20000)]
MAX_DOWNLOAD_BYTES = 50 * 1024 * 1024


def google_get(session, url, params, *, stream=False):
    from google.auth.exceptions import GoogleAuthError
    from requests.exceptions import RequestException

    try:
        response = session.get(url, params=params, timeout=20, allow_redirects=False, stream=stream)
    except GoogleAuthError:
        raise ValueError("Google login expired or could not refresh. Run the login command again.") from None
    except RequestException:
        raise ValueError("Google API could not be reached.") from None
    if response.status_code != 200:
        response.close()
        raise ValueError(f"Google API returned HTTP {response.status_code}. Check API access and account permissions.")
    return response


def read_page(session, url, params):
    with google_get(session, url, params) as response:
        try:
            return response.json()
        except ValueError:
            raise ValueError("Google API returned an unreadable response.") from None


def drive_literal(value):
    escaped = value.replace("\\", "\\\\").replace("'", "\\'")
    return f"'{escaped}'"


def resource_path(notebook):
    match = re.fullmatch(r"(?:https://notebook\.google\.com/notebook/|notebooks/)?([A-Za-z0-9_-]+)", notebook)
    if match is None:
        raise ValueError("Provide a notebook ID, resource name or notebook.google.com link.")
    return match[1]


def register_drive(server, open_session):
    @server.tool()
    def search_drive_files(
        name: str = "", mime_type: str = "", limit: PageSize = 20, page_token: str = ""
    ) -> dict:
        """Find Drive metadata by name prefix and/or MIME type. With no filters, show recent files."""
        filters = ["trashed = false"]
        if name.strip():
            filters.append("name contains " + drive_literal(name.strip()))
        if mime_type.strip():
            filters.append("mimeType = " + drive_literal(mime_type.strip()))
        params = {
            "q": " and ".join(filters),
            "pageSize": limit,
            "fields": "files(id,name,mimeType,webViewLink,modifiedTime),nextPageToken",
            "orderBy": "modifiedTime desc",
            "supportsAllDrives": "true",
            "includeItemsFromAllDrives": "true",
        }
        if page_token:
            params["pageToken"] = page_token
        with open_session() as session:
            return read_page(session, DRIVE_FILES, params)


def drive_file_url(file_id):
    if not re.fullmatch(r"[A-Za-z0-9_-]+", file_id):
        raise ValueError("Provide the file ID returned by search_drive_files.")
    return f"{DRIVE_FILES}/{file_id}"


def drive_chunks(response):
    from requests.exceptions import RequestException

    try:
        yield from response.iter_content(chunk_size=65536)
    except RequestException:
        raise ValueError("Drive download was interrupted.") from None


def register_drive_content(server, open_session, download_dir):
    @server.tool()
    def read_drive_document(
        file_id: str, offset: TextOffset = 0, limit: TextLimit = 12000,
    ) -> dict:
        """Read plain text from a selected Google Docs file ID. Use next_offset to continue."""
        url = drive_file_url(file_id)
        with open_session() as session:
            with google_get(session, url + "/export", {"mimeType": "text/plain"}) as response:
                text = response.content.decode("utf-8-sig")
        end = offset + limit
        return {"file_id": file_id, "text": text[offset:end], "next_offset": end if end < len(text) else None}

    @server.tool()
    def download_drive_file(file_id: str) -> dict:
        """Download a selected PDF or other binary Drive file to a private local folder (50 MiB maximum)."""
        url = drive_file_url(file_id)
        with open_session() as session:
            resource = read_page(session, url, {"fields": "name,mimeType,size", "supportsAllDrives": "true"})
            mime_type = resource["mimeType"]
            if mime_type.startswith("application/vnd.google-apps."):
                raise ValueError("This tool downloads stored files. For a Google Docs document use read_drive_document.")
            if int(resource.get("size", 0)) > MAX_DOWNLOAD_BYTES:
                raise ValueError("Drive file exceeds the 50 MiB download limit.")

            download_dir.mkdir(parents=True, mode=0o700, exist_ok=True)
            if download_dir.is_symlink() or stat.S_IMODE(download_dir.stat().st_mode) & 0o077:
                raise ValueError("Drive download directory must be private (mode 0700).")
            suffix = Path(resource["name"]).suffix
            if not re.fullmatch(r"\.[A-Za-z0-9]{1,10}", suffix):
                suffix = ""

            params = {"alt": "media", "supportsAllDrives": "true"}
            with google_get(session, url, params, stream=True) as response:
                with NamedTemporaryFile(dir=download_dir, prefix="drive-", suffix=suffix, delete=False) as output:
                    path = Path(output.name)
                    size = 0
                    try:
                        for chunk in drive_chunks(response):
                            size += len(chunk)
                            if size > MAX_DOWNLOAD_BYTES:
                                raise ValueError("Drive file exceeds the 50 MiB download limit.")
                            output.write(chunk)
                        output.close()
                    except BaseException:
                        path.unlink(missing_ok=True)
                        raise
        return {"name": resource["name"], "mime_type": mime_type, "path": str(path), "size_bytes": size}


def register_notebook(server, open_session):
    @server.tool()
    def find_notebooks(title: str = "", limit: PageSize = 20) -> dict:
        """Find accessible notebooks by case-insensitive title substring. Omit title to list notebooks."""
        needle = title.strip().casefold()
        params = {"pageSize": 100, "fields": "notebooks(name,displayName),nextPageToken"}
        notebooks = []
        with open_session() as session:
            while True:
                page = read_page(session, NOTEBOOKS, params)
                for item in page.get("notebooks", []):
                    if needle not in item.get("displayName", "").casefold():
                        continue
                    if len(notebooks) == limit:
                        return {"notebooks": notebooks, "truncated": True}
                    identifier = resource_path(item["name"])
                    notebooks.append({**item, "url": f"https://notebook.google.com/notebook/{identifier}"})
                if not page.get("nextPageToken"):
                    return {"notebooks": notebooks, "truncated": False}
                params["pageToken"] = page["nextPageToken"]

    @server.tool()
    def list_notebook_sources(notebook: str, limit: PageSize = 40, page_token: str = "") -> dict:
        """List source titles and original URLs for a notebook ID or link. Use nextPageToken to continue."""
        url = f"{NOTEBOOKS}/{resource_path(notebook)}/sources"
        params = {
            "pageSize": limit,
            "fields": "sources(name,displayName,mimeType,originalUrl,webContent(url)),nextPageToken",
        }
        if page_token:
            params["pageToken"] = page_token
        with open_session() as session:
            return read_page(session, url, params)


def authorized_session(credentials_file, service, project):
    from google.auth.transport.requests import AuthorizedSession
    from google.oauth2.credentials import Credentials

    scope = SCOPES[service]
    try:
        if stat.S_IMODE(credentials_file.stat().st_mode) & 0o077:
            raise ValueError("Credential file must be private (mode 0600).")
        credentials = Credentials.from_authorized_user_file(str(credentials_file))
        if set(credentials.scopes or []) != {scope}:
            raise ValueError("The saved OAuth scope does not match this server.")
    except (OSError, ValueError):
        raise ValueError(f"{service}: missing or invalid read-only login. Run the login command.") from None
    session = AuthorizedSession(credentials)
    session.headers["x-goog-user-project"] = project
    return session


def serve(service, credentials_file, project):
    server = MCPServer(service)

    def open_session():
        return authorized_session(credentials_file, service, project)

    if service == "google-drive":
        register_drive(server, open_session)
    elif service == "google-drive-content":
        download_dir = Path.home() / ".local/state/sejong-mcp/drive-downloads"
        register_drive_content(server, open_session, download_dir)
    else:
        register_notebook(server, open_session)
    server.run(transport="stdio")


def save_credentials(credentials_file, credentials):
    credentials_file.parent.mkdir(parents=True, mode=0o700, exist_ok=True)
    with NamedTemporaryFile(mode="w", dir=credentials_file.parent, delete=False) as pending:
        pending_path = Path(pending.name)
        try:
            pending.write(credentials.to_json())
            pending.close()
            pending_path.replace(credentials_file)
        finally:
            pending_path.unlink(missing_ok=True)


def login(service, credentials_file, oauth_client):
    from google_auth_oauthlib.flow import InstalledAppFlow

    scope = SCOPES[service]
    try:
        flow = InstalledAppFlow.from_client_secrets_file(
            str(oauth_client), scopes=[scope], autogenerate_code_verifier=True,
        )
        credentials = flow.run_local_server(
            host="127.0.0.1", port=0, timeout_seconds=300, prompt="consent",
            authorization_prompt_message="Complete the Google login in your browser.",
        )
        if set(credentials.granted_scopes or credentials.scopes or []) != {scope}:
            raise ValueError("Unexpected scope")
        if not credentials.refresh_token:
            raise ValueError("Missing refresh token")
        save_credentials(credentials_file, credentials)
    except Exception as error:
        # OAuth errors can contain request details; only report the error type.
        raise SystemExit(f"{service} login failed ({type(error).__name__}). Check account, scope and consent.") from None
    print(f"{service}: read-only login saved.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("service", choices=SCOPES)
    parser.add_argument("--credentials", required=True, type=Path)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--project", help="Start stdio MCP with this Google Cloud quota project.")
    mode.add_argument("--login", type=Path, metavar="OAUTH_CLIENT_JSON", help="Authorize and save local credentials.")
    args = parser.parse_args()
    if args.login:
        login(args.service, args.credentials, args.login)
    else:
        serve(args.service, args.credentials, args.project)


if __name__ == "__main__":
    main()

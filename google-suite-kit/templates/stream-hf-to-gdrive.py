"""
Parameterized zero-local-traffic streaming template:
Hugging Face Hub -> Colab RAM (32 MiB chunks) -> Google Drive v3 Resumable Upload API.

Required env vars:
  HF_REPO_ID        e.g. "NousResearch/Hermes-3-Llama-3.1-405B-FP8"
  GDRIVE_FOLDER_ID  Target Google Drive folder ID
  USER_PROJECT_ID   GCP project ID with drive.googleapis.com enabled (for X-Goog-User-Project)
  GDRIVE_ADC_B64    Base64-encoded OAuth credentials JSON (from google-colab-cli keyring)
"""

import base64
import concurrent.futures
import json
import os
import time
import urllib.parse
import urllib.request

from google.auth.transport.requests import Request
from google.oauth2.credentials import Credentials
from huggingface_hub import HfApi

CHUNK_SIZE = 32 * 1024 * 1024  # 32 MiB (must be a multiple of 256 KiB)
WORKERS = 3


def load_credentials() -> Credentials:
    raw = base64.b64decode(os.environ["GDRIVE_ADC_B64"]).decode("utf-8")
    creds = Credentials.from_authorized_user_info(json.loads(raw))
    if not creds.valid and creds.refresh_token:
        creds.refresh(Request())
    return creds


def create_resumable_session(token: str, user_project: str, filename: str, parent_id: str, total_size: int) -> str:
    url = "https://www.googleapis.com/upload/drive/v3/files?uploadType=resumable"
    body = json.dumps({"name": filename, "parents": [parent_id]}).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=body,
        method="POST",
        headers={
            "Authorization": f"Bearer {token}",
            "X-Goog-User-Project": user_project,
            "Content-Type": "application/json; charset=UTF-8",
            "X-Upload-Content-Length": str(total_size),
        },
    )
    with urllib.request.urlopen(req) as resp:
        return resp.headers["Location"]


def stream_one_file(repo_id: str, filename: str, size: int, folder_id: str, user_project: str, creds: Credentials):
    if not creds.valid:
        creds.refresh(Request())
    session_uri = create_resumable_session(creds.token, user_project, filename, folder_id, size)
    hf_url = f"https://huggingface.co/{repo_id}/resolve/main/{urllib.parse.quote(filename)}"
    offset = 0
    with urllib.request.urlopen(hf_url) as src:
        while offset < size:
            buf = src.read(CHUNK_SIZE)
            if not buf:
                break
            end = offset + len(buf) - 1
            for attempt in range(5):
                put_req = urllib.request.Request(
                    session_uri,
                    data=buf,
                    method="PUT",
                    headers={
                        "Content-Length": str(len(buf)),
                        "Content-Range": f"bytes {offset}-{end}/{size}",
                    },
                )
                try:
                    with urllib.request.urlopen(put_req) as put_resp:
                        if put_resp.status in (200, 201):
                            return filename
                except urllib.error.HTTPError as e:
                    if e.code == 308:
                        break
                    if e.code in (429, 500, 502, 503):
                        time.sleep(2 ** attempt)
                        continue
                    raise
            offset += len(buf)
    return filename


def main():
    repo_id = os.environ["HF_REPO_ID"]
    folder_id = os.environ["GDRIVE_FOLDER_ID"]
    user_project = os.environ["USER_PROJECT_ID"]
    creds = load_credentials()
    info = HfApi().model_info(repo_id, files_metadata=True)
    files = [(s.rfilename, s.size) for s in info.siblings if s.size]
    with concurrent.futures.ThreadPoolExecutor(max_workers=WORKERS) as pool:
        futures = [
            pool.submit(stream_one_file, repo_id, name, size, folder_id, user_project, creds)
            for name, size in files
        ]
        for f in concurrent.futures.as_completed(futures):
            print("Uploaded:", f.result())


if __name__ == "__main__":
    main()

import json
import threading
import urllib.error
import urllib.request

import pytest

from app import make_server


@pytest.fixture
def base_url():
    server = make_server(port=0)
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    yield f"http://127.0.0.1:{server.server_port}"
    server.shutdown()
    server.server_close()


def get(url):
    try:
        with urllib.request.urlopen(url) as response:
            return response.status, json.load(response)
    except urllib.error.HTTPError as error:
        return error.code, json.load(error)


def test_health(base_url):
    assert get(f"{base_url}/health") == (200, {"status": "ok"})


def test_root(base_url):
    assert get(f"{base_url}/") == (200, {"message": "hello"})


def test_unknown_path_is_404(base_url):
    assert get(f"{base_url}/nope") == (404, {"error": "not found"})

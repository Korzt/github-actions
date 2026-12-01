import pytest

from app import greet


def test_greet():
    assert greet("ci") == "hello ci"


def test_template_keeps_consumer_pytest():
    # requirements.txt pins pytest the way a consumer would; python.yml's own
    # install must not replace it.
    assert pytest.__version__ == "8.1.1"

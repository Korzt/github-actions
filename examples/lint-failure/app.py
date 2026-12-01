"""Fixture: format-clean and fully covered, but fails `ruff check` on F401."""

import os


def greet(name):
    return f"hello {name}"

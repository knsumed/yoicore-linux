# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Exit codes (architecture §10.2) and the exception that carries them."""

OK = 0
USAGE = 1
POLICY = 2
EMERGE_FAILED = 3
FALLBACK_EXHAUSTED = 4
SYNC_FAILED = 5


class YoiError(Exception):
    """An error that ends the command with a given exit code."""

    def __init__(self, message: str, code: int):
        super().__init__(message)
        self.code = code


class NotResolved(YoiError):
    """emerge stopped before it built or installed anything."""

    def __init__(self):
        super().__init__("emerge could not do this; its message is above", EMERGE_FAILED)

#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "${BASH_SOURCE[0]%/*}/../.." && pwd)
python3 - "$root/escpos" <<'PY'
import os
import pty
import select
import subprocess
import sys
import tempfile
import termios
import tty
from contextlib import contextmanager


@contextmanager
def printer():
    master, slave = pty.openpty()
    try:
        tty.setraw(slave)
        # A printer returns 0x1a as data, not the terminal's suspend character.
        attrs = termios.tcgetattr(slave)
        attrs[6][termios.VSUSP] = 0
        termios.tcsetattr(slave, termios.TCSANOW, attrs)
        with subprocess.Popen(
            [sys.argv[1], "status"],
            env=dict(os.environ, PRINTER=os.ttyname(slave)),
            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        ) as process:
            yield master, process
    finally:
        os.close(slave)
        os.close(master)


def expect_query(master, query):
    assert select.select([master], [], [], 3)[0], "no status query"
    assert os.read(master, 64) == bytes([0x10, 0x04, query])


def exchange(master, query, reply):
    expect_query(master, query)
    os.write(master, reply)


with printer() as (master, process):
    exchange(master, 1, b"\x3a")
    exchange(master, 2, b"\x56")
    exchange(master, 3, b"\x1a")
    exchange(master, 4, b"\x1e")
    stdout, stderr = process.communicate(timeout=4)
    assert process.returncode == 0 and not stderr
    assert stdout == b"""offline
Drawer pin 3: low
Waiting for online recovery: yes
Feed button: released
Cover open: yes
Manual paper feed: no
Stopped for paper end: no
Error present: yes
Recoverable error: no
Cutter error: yes
Unrecoverable error: no
Automatically recoverable error: no
Paper near end: yes
Paper out: no
Raw Status bytes: 0x3A 0x56 0x1A 0x1E
"""

with printer() as (master, process):
    exchange(master, 1, b"\x16")
    expect_query(master, 2)
    assert process.communicate(timeout=4) == (b"", b"status: no reply from printer for query 2\n")
    assert process.returncode == 2

with printer() as (master, process):
    exchange(master, 1, b"\x12")
    exchange(master, 2, b"\x12")
    exchange(master, 3, b"\x00")
    assert process.communicate(timeout=4) == (b"", b"status: invalid printer reply for query 3\n")
    assert process.returncode == 2

# A file at EOF mimics the device returning zero bytes without blocking.
with tempfile.NamedTemporaryFile() as device:
    result = subprocess.run(
        [sys.argv[1], "status"],
        env=dict(os.environ, PRINTER=device.name),
        capture_output=True, timeout=15,
    )
    assert result.returncode == 2
    assert result.stdout == b""
    assert result.stderr == b"status: no reply from printer for query 1\n"
    assert device.read() == b"\x10\x04\x01"
PY

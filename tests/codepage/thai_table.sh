#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "${BASH_SOURCE[0]%/*}/../.." && pwd)
source "$root/tests/assert_output.sh"

assert_output 'Thai Character Code 11 selection' '\033t\025' none '' "$root/escpos" codepage 21

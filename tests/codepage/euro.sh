#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "${BASH_SOURCE[0]%/*}/../.." && pwd)
source "$root/tests/assert_output.sh"

assert_output 'CP858 selection after initialization' '\033@\033t\023' none '' "$root/escpos" --init codepage 19

#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "${BASH_SOURCE[0]%/*}/../.." && pwd)

set +e
output=$(PRINTER=/dev/stdout "$root/escpos" codepage CP850 2>&1)
status=$?
set -e

[[ $status == 2 ]]
[[ $output == 'codepage: unsupported TM-T88V table; use 0-5, 11-21, 26, 30-53, or 255' ]]

#!/usr/bin/env bash
# BigWigs builds and uploads in one process. Gate its archive before the first upload.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
packager=${1:?Pass the pinned BigWigs release.sh}
mode=(-d)
if [[ ${2:-} == --publish ]]; then
    [[ ${GITHUB_REF:-} == refs/tags/v* ]] || exit 1
    sh tools/check-version.sh "$GITHUB_REF_NAME"
    mode=()
fi
script=$(mktemp)
trap 'rm -f "$script"' EXIT
# Fail closed if the pinned upload boundary changes.
python3 - "$packager" "$script" <<'PY'
from pathlib import Path
import sys

source = Path(sys.argv[1]).read_text()
boundary = 'if [[ -z $skip_upload && -n $archive && -s $archive ]]; then'
if source.count(boundary) != 1:
    sys.exit('Review the BigWigs upload boundary before changing the pin')
gate = 'python3 "$topdir/tools/check_package.py" "$archive" || exit 1\n'
Path(sys.argv[2]).write_text(source.replace(boundary, gate + boundary))
PY
"$BASH" "$script" -t "$root" -u "${mode[@]}"

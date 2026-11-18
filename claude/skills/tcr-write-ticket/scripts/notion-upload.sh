#!/usr/bin/env bash
# Usage: notion-upload.sh <upload_url> <authorization header value> <file>
# upload_url and authorization come from the notion-create-file-upload tool result.
set -euo pipefail
[ $# -eq 3 ] || { echo "usage: $0 <upload_url> <authorization> <file>" >&2; exit 1; }
curl -sSf -X POST "$1" -H "authorization: $2" -F "file=@$3"
echo

#!/bin/zsh
# Check a saved key against a read-only URL. Prints ONLY the HTTP status code, never the key or the body.
# Usage: check-key.sh VAR FILE URL [HEADER]
#   HEADER defaults to "Authorization: Bearer"; give e.g. "x-api-key" for APIs that use their own header.
set -eu
setopt extendedglob
(( $# >= 3 )) || { echo "usage: check-key.sh VAR FILE URL [HEADER]" >&2; exit 2; }
var=$1 file=$2 url=$3 header=${4:-"Authorization: Bearer"}
[[ $var =~ '^[A-Z][A-Z0-9_]*$' ]] || { echo "bad variable name: $var" >&2; exit 2; }
[[ -r $file ]] || { echo "cannot read $file" >&2; exit 3; }

# Read the value without sourcing the file (sourcing would expand $ and run code).
line=$(grep -E "^[[:space:]]*(export[[:space:]]+)?${var}[[:space:]]*=" "$file" | tail -n 1 || true)
[[ -n $line ]] || { echo "$var not found in $file" >&2; exit 3; }
value=${line#*=}
value=${value##[[:space:]]#}
value=${value%%[[:space:]]#}
if [[ $value == \'*\' || $value == \"*\" ]]; then value=${value[2,-2]}; fi
[[ -n $value ]] || { echo "$var is empty in $file" >&2; exit 3; }

if [[ $header == "Authorization: Bearer" ]]; then h="Authorization: Bearer $value"; else h="$header: $value"; fi
# Pass the header through curl's config on stdin (printf is a zsh builtin), so it never shows in ps.
code=$(printf 'header = "%s"\n' "$h" | curl -s -o /dev/null -w '%{http_code}' --max-time 20 -K - "$url" || true)
echo "$var -> HTTP ${code:-000}"

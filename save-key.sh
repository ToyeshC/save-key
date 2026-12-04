#!/bin/zsh
# Save the key on the clipboard as VAR='value' in FILE (owner-only), then empty the clipboard.
# Usage: save-key.sh VAR FILE. Never prints the key. macOS + zsh only (pbpaste/pbcopy).
set -eu
(( $# == 2 )) || { echo "usage: save-key.sh VAR FILE" >&2; exit 2; }
var=$1 file=$2
[[ $var =~ '^[A-Z][A-Z0-9_]*$' ]] || { echo "bad variable name: $var" >&2; exit 2; }
command -v pbpaste >/dev/null || { echo "pbpaste not found: this script needs macOS" >&2; exit 4; }

setopt extendedglob
raw=$(pbpaste)
# Trim only the ends; whitespace inside means it is not a single-line key.
key=${raw##[[:space:]]#}
key=${key%%[[:space:]]#}
[[ -n $key ]] || { echo "clipboard is empty: copy the key first" >&2; exit 3; }
if [[ $key == *[[:space:]]* ]]; then
  echo "clipboard has spaces or line breaks inside: not a single-line key, nothing saved." >&2
  echo "(multi-line secrets such as PEM or JSON need a file of their own, not an env line)" >&2
  exit 5
fi
[[ $key != *\'* ]] || { echo "key contains a single quote: cannot store it safely quoted, nothing saved" >&2; exit 5; }

umask 077
mkdir -p "${file:h}"
[[ -e $file ]] || : > "$file"
pattern="^[[:space:]]*(export[[:space:]]+)?${var}[[:space:]]*="
target=${file:A}   # follow symlinks so a linked .env stays a link
tmp=$(mktemp "$target.XXXXXX")
trap 'rm -f "$tmp"' EXIT

replaced=""
if grep -Eq "$pattern" "$target"; then
  cp -p "$target" "$target.bak"
  chmod 600 "$target.bak"
  replaced=" (old value kept in $target.bak)"
fi
grep -Ev "$pattern" "$target" > "$tmp" || true
printf "%s='%s'\n" "$var" "$key" >> "$tmp"
chmod 600 "$tmp"
mv "$tmp" "$target"
trap - EXIT

pbcopy </dev/null
echo "saved $var to $target (${#key} chars)$replaced"
echo "system clipboard emptied; clipboard-history apps or Universal Clipboard may still hold a copy"

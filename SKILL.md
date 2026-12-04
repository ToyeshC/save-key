---
name: save-key
description: Save an API key or token from the user's clipboard into the right env file, without the key appearing in chat. Use when the user says they copied a key and asks to save or store it ("save the <service> key", "/save-key <service>").
---

# Save a key from the clipboard

The user copies a key, then names the service. Save it as `VAR='value'` in an env file that only the user can read. Never print, echo, cat or log the key, and never read the file back in a way that shows the value.

Requires macOS and zsh (the scripts use `pbpaste`/`pbcopy`). Both scripts sit next to this file: use this skill's base directory (given when the skill loads) as `<skill-dir>`.

## 1. Choose the variable name
Use the first that applies:
1. The user named the variable: use it.
2. The current repo already reads one. Search for the service name in env-var form:
   `rg -o "\b[A-Z0-9_]*<SERVICE>[A-Z0-9_]*\b" -g '!node_modules' -g '!.git' | sort | uniq -c`
   with `<SERVICE>` as the uppercased service name. Also check `.env.example`, `.dev.vars.example` and `process.env.` / `env.` reads. The search also finds `*_BASE_URL`, `*_MODEL` and `*_ENDPOINT` names: pick the one ending in `KEY`, `TOKEN` or `SECRET`. If several fit, ask.
3. Otherwise use `<SERVICE>_API_KEY`, with the service name uppercased.

## 2. Choose the file
Use the first that applies:
1. The user named a file: use it.
2. Find how this project loads env vars (dotenv path, `.dev.vars`, a `set -a; . file` in scripts, memory and project notes). Use a file that the code or the documented run steps actually read. A key stored where nothing reads it is useless.
3. The project already keeps keys in a file outside the repo for this project, named in memory or project notes (for example a `.env` under `~/.config/<project>/`). Never pick another project's file from a directory listing.
4. Otherwise use `~/.config/<repo-name>/.env`, and tell the user how to load it (`set -a; . <file>; set +a`), because nothing reads it yet.

Never write into a file inside a git repo unless git ignores it (`git check-ignore <file>`).

## 3. Save
State the variable and file in one line, then run:

```
<skill-dir>/save-key.sh <VAR> <FILE>
```

What the script does:
- Trims whitespace at the ends only. It refuses a value with spaces or line breaks inside (a copied message, a PEM or a JSON credential) and a value with a single quote. Nothing is saved then.
- Removes old `VAR=` and `export VAR=` lines. If one existed, it first copies the file to `<FILE>.bak` (mode 600).
- Writes `VAR='value'` (single quotes, so `$` and `#` survive both shell sourcing and dotenv).
- Follows a symlinked file and writes to its target, so the link stays.
- Uses a temp file plus `mv`, removed on failure. Mode 600.
- Empties the clipboard and prints only the name, the file, the length and whether a backup was made.

If it says the clipboard is empty or has spaces inside, ask the user to copy just the key and try again. If the shell can't reach the clipboard, give the user the same command to run with a `!` prefix.

## 4. Confirm
Report the variable, the file and the length. Say the system clipboard was emptied, but clipboard-history apps or Universal Clipboard may still hold a copy; suggest clearing that history if they use one.

If the service has a cheap read-only endpoint (a model list, `whoami`), check the key with the script, never with your own curl:

```
<skill-dir>/check-key.sh <VAR> <FILE> <URL> [HEADER]
```

It prints only `VAR -> HTTP <code>`. `HEADER` defaults to `Authorization: Bearer`; pass the header name for APIs that use their own (for example `x-api-key`). 200 means the key works; 401 or 403 means the key is wrong or lacks access. If a backup was made and the check fails, offer to restore `<FILE>.bak`.

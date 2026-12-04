# save-key

A small quality-of-life skill for [Claude Code](https://claude.com/claude-code).

Copy an API key, then tell Claude to save it. The key goes into an env file, never into the chat, and the clipboard is emptied afterwards.

![save-key demo: copy a key, say "save the openai key", and Claude saves and checks it](demo.gif)

An example session (the output is illustrative):

```text
you    ⧉ (copied sk-proj-…)
you    save the openai key

claude ▸ Saving OPENAI_API_KEY to ~/.config/my-app/.env
       ▸ saved OPENAI_API_KEY to ~/.config/my-app/.env (51 chars)
       ▸ system clipboard emptied; clipboard-history apps or
         Universal Clipboard may still hold a copy
       ▸ OPENAI_API_KEY -> HTTP 200
```

The key itself never appears in the conversation.

---

## What it does

| | |
|---|---|
| **Saves from the clipboard** | Reads the copied key and writes `VAR='value'` to an env file that only you can read (mode `600`). |
| **Keeps the key out of chat** | Claude runs a script that prints the variable name, file and length, never the value. |
| **Empties the clipboard** | Clears the system clipboard after saving. |
| **Checks the key works** | Optionally calls a read-only endpoint and reports only the HTTP status (`200` = works, `401`/`403` = wrong or no access). |
| **Keeps a backup** | If the variable already existed, the old file is copied to `<file>.bak` first. |

## Requirements

- macOS (uses `pbpaste` and `pbcopy`)
- zsh (the default shell on macOS)
- Claude Code

## Install

```sh
git clone https://github.com/ToyeshC/save-key ~/.claude/skills/save-key
```

Claude Code picks up the skill on its next start, or run `/reload-skills`.

## Use

1. Copy the key (only the key, not a sentence around it).
2. Ask Claude, for example:
   - `save the openai key`
   - `save the stripe key as STRIPE_SECRET_KEY in .env`
   - `/save-key anthropic`

Claude chooses the variable name and file:

- **Variable:** the name you give, else the name the current project already reads (e.g. `OPENAI_API_KEY`), else `<SERVICE>_API_KEY`.
- **File:** the file you name, else the file the project loads env vars from, else `~/.config/<repo-name>/.env`. Claude will not write into a git-tracked file unless git ignores it.

## What the scripts do

**`save-key.sh VAR FILE`**

- Trims whitespace at the ends of the clipboard.
- Refuses a value with spaces or line breaks inside (a copied sentence, a PEM key, a JSON credential), and a value containing a single quote. Nothing is saved in those cases.
- Removes any old `VAR=` or `export VAR=` line, then writes `VAR='value'`.
- Follows symlinks, so a linked `.env` stays linked.
- Writes through a temp file and `mv`, and sets mode `600`.
- Empties the clipboard and prints only the name, the file and the length.

**`check-key.sh VAR FILE URL [HEADER]`**

- Reads the value from the file without sourcing it.
- Sends one request to `URL`, with the key in `Authorization: Bearer` by default or in the header you name (e.g. `x-api-key`).
- Passes the header through curl's config on stdin, so the key doesn't show up in `ps`.
- Prints only `VAR -> HTTP <code>`.

## Files

```
SKILL.md        instructions Claude follows
save-key.sh     saves the clipboard key to an env file
check-key.sh    checks a saved key against a read-only endpoint
demo.gif        the demo above
LICENSE         MIT
```

## Limits

- Single-line keys only. Multi-line secrets need their own file.
- Keys with a single quote are refused, because they can't be stored safely in single quotes.
- The clipboard is cleared, but clipboard-history apps and Universal Clipboard can keep a copy. Clear their history if you use one.
- Nothing here encrypts the file. It is protected by file permissions only.

## License

MIT. Use, copy, change and share it freely, including in commercial work. See [LICENSE](LICENSE).

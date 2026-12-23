# Claude setup

Sets up Claude Code on a new PC or microVM: my skill, hook, status line, settings and plugins.
Works on Ubuntu and Debian.

## Use it

1. Install Claude Code and sign in.
2. Get this folder onto the machine (`git clone`). For a microVM, skip steps 2 and 3 and see "Docker microVM" below.
3. Run `./setup.sh`, then restart any open Claude session.

You can also run one step at a time:

| Command | What it does |
|---|---|
| `./steps/01-check.sh` | Checks for Ubuntu or Debian, and Claude Code |
| `./steps/02-tools.sh` | Installs git, curl, jq and Node if missing |
| `./steps/03-files.sh` | Copies everything in `files/` into `~/.claude` |
| `./steps/04-settings.sh` | Adds missing settings from `config/settings.json` |
| `./steps/05-plugins.sh` | Installs missing plugins from `config/plugins.txt`, and the plannotator program |
| `./steps/06-verify.sh` | Checks everything, changes nothing |

Rerunning is safe. Files that would be replaced are first copied to `~/.claude/setup-backups/`.

## Change it

- **Add a plugin:** add a line to `config/plugins.txt`, then run step 05.
- **Add a skill:** put its folder in `files/skills/`, then run step 03.
- **Add a setting:** edit `config/settings.json`, then run step 04. A value already set on a machine
  is kept, so to change one there, use Claude or edit `~/.claude/settings.json`.
- **Remove something:** deleting it here does not remove it from machines already set up.
- Edits made directly in `~/.claude` are not copied back here. Step 03 replaces them (after a backup).

Update plugins with `claude plugin update <name>@<marketplace>`; the setup only installs missing ones.
To update plannotator's program and plugins together:

    curl -fsSL https://plannotator.ai/install.sh | bash -s -- --non-interactive --no-extras --skip-codex \
      --skip-gemini --skip-kiro --skip-vibe --skip-opencode --skip-qwen --skip-zcode

## Docker microVM (sbx)

Run on the PC. It copies this folder in and runs the setup there:

    ./microvm.sh <microvm-name>

Run it again after changing anything here. Docker's own hooks are kept. Its status line prints
nothing, so step 04 swaps in `statusline-sbx.sh`, which runs Docker's command and then shows mine.

Plannotator pages from the microVM open on the PC at http://localhost:19432. Only one microVM can use
that port at a time, and it shows one page at a time.

While a page is open, the microVM's status line shows **Annotate**. Ctrl+click it to open the page.

## Comment on plans, code and files

[Plannotator](https://github.com/backnotprop/plannotator) opens a page in the browser where you mark things
up and send your comments back to Claude.

| Do this | To comment on |
|---|---|
| Type `/plan` and your request | The plan, when it is ready |
| `/plannotator-review` | Uncommitted changes, or a pull request if you add its URL |
| `/plannotator-annotate <file, folder or URL>` | That file, folder or page |
| `/plannotator-last` | Claude's last message |

Its Share button makes a link that anyone who has it can read. To turn sharing off, set
`PLANNOTATOR_SHARE=disabled`.

## Never commit

Credentials, chat history, or work hostnames and paths. `.gitignore` blocks the usual files, not text
pasted into other files.

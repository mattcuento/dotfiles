# Dotfiles

Personal configuration files using the **mirror home directory pattern**: this
repo mirrors `~` so setup is a matter of symlinking `.config/` (and a couple of
root-level files) into place.

## The stack

| Area       | Tool                     | Config location                    |
| ---------- | ------------------------ | ---------------------------------- |
| Shell      | **fish** + **Starship**      | `.config/fish/`, `.config/starship.toml` |
| Multiplexer| **Rex** (Superlogical)   | `.config/rex/init.lua`             |
| VCS        | **git** + **jujutsu (jj)** | `.gitconfig`, `.config/jj/config.toml` |
| Editor     | **Neovim** (LazyVim)     | `.config/nvim/`                    |
| Terminal   | **Ghostty**              | `.config/ghostty/`                 |
| Keyboard   | **ZSA Voyager**          | [Oryx layout](https://configure.zsa.io/voyager/layouts/ZGdl5/latest/0) |
| GitHub CLI | **gh**                   | `.config/gh/`                      |
| AI skills  | **Claude + Codex**       | `.claude/skills/`, `.codex/skills/` |
| AI instructions | **Claude Code + Codex + Antigravity** | `.config/agents/AGENTS.md` |
| Launcher   | **Raycast**              | Encrypted settings export (not tracked) |

## Structure

```
dotfiles/
├── .gitconfig                  # → ~/.gitconfig (identity + GPG signing)
├── .gitignore                  # Excludes machine-specific/transient files
├── README.md
├── .claude/skills/             # portable Claude skills
├── .codex/skills/              # portable Codex skills (not managed .system skills)
└── .config/                    # → ~/.config/
    ├── agents/
    │   └── AGENTS.md           # global agent instructions (see below)
    ├── fish/                   # fish shell (lockfile-only, see below)
    │   ├── config.fish
    │   └── fish_plugins        # fisher plugin manifest
    ├── starship.toml           # shell prompt
    ├── jj/
    │   └── config.toml
    ├── k9s/
    │   ├── config.yaml
    │   └── skins/
    ├── rex/
    │   ├── init.lua            # key bindings, scratch pane, agent tab
    │   └── tab-status.lua      # rex-tab-status (agent status emoji on tabs)
    ├── ghostty/
    │   ├── config
    │   └── shaders/
    │       └── shader.glsl      # custom terminal shader
    ├── nvim/                   # LazyVim
    │   ├── init.lua
    │   ├── lazy-lock.json      # plugin lockfile
    │   └── lua/{config,plugins}/
    ├── gh/
    │   └── config.yml
    └── gh-dash/
        └── config.yml
```

## Fresh machine setup

Start with Apple's command-line tools and Homebrew:

```bash
# 1. macOS build tools and Homebrew
xcode-select --install
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 2. Core tools required by these dotfiles
brew install fish starship jj jjui neovim gh \
             fzf zoxide eza bat ripgrep fd jq fx \
             gnupg pinentry-mac stylua tuicr cormacrelf/tap/dark-notify \
             bottom shfmt shellcheck yq dust direnv mergiraf
brew install --cask ghostty raycast bitwarden font-fira-code-nerd-font codex
# Rex (terminal multiplexer): install Rex.app from https://www.superlogical.com/rex

# 3. Install Pi
curl -fsSL https://pi.dev/install.sh | sh

# Restart the shell so Pi's install directory is on PATH, then install packages.
pi install npm:pi-claude-bridge

# 4. Make fish the login shell
echo (which fish) | sudo tee -a /etc/shells
chsh -s (which fish)

# 5. Clone, initialize jj, and link each managed tool
git clone https://github.com/mattcuento/dotfiles.git ~/.dotfiles
cd ~/.dotfiles && jj git init --colocate
mkdir -p ~/.config ~/.config/gh
mkdir -p ~/.claude/skills ~/.codex/skills
ln -s ~/.dotfiles/.config/fish ~/.config/fish
ln -s ~/.dotfiles/.config/starship.toml ~/.config/starship.toml
ln -s ~/.dotfiles/.config/ghostty ~/.config/ghostty
ln -s ~/.dotfiles/.config/rex ~/.config/rex
ln -s ~/.dotfiles/.config/jj ~/.config/jj
ln -s ~/.dotfiles/.config/k9s ~/.config/k9s
ln -s ~/.dotfiles/.config/nvim ~/.config/nvim
ln -s ~/.dotfiles/.config/gh/config.yml ~/.config/gh/config.yml
ln -s ~/.dotfiles/.config/gh-dash ~/.config/gh-dash
ln -s ~/.dotfiles/.gitconfig ~/.gitconfig
ln -s ~/.dotfiles/.claude/skills/gh-stack ~/.claude/skills/gh-stack
ln -s ~/.dotfiles/.claude/skills/jj ~/.claude/skills/jj
ln -s ~/.dotfiles/.codex/skills/gh-stack ~/.codex/skills/gh-stack
ln -s ~/.dotfiles/.codex/skills/jj ~/.codex/skills/jj
# One instructions file, read by Claude Code, Codex and Antigravity
mkdir -p ~/.gemini ~/notes
ln -s ~/.dotfiles/.config/agents ~/.config/agents
ln -s ~/.config/agents/AGENTS.md ~/.claude/CLAUDE.md
ln -s ~/.config/agents/AGENTS.md ~/.codex/AGENTS.md
ln -s ~/.config/agents/AGENTS.md ~/.gemini/AGENTS.md
touch ~/notes/lessons.md

# 6. Install fish plugins (fisher reads fish_plugins)
curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source
fisher update

# 7. First nvim launch installs LazyVim plugins; authenticate gh and install extensions
nvim +qa
gh auth login
gh extension install dlvhdr/gh-dash

# 8. Import the latest encrypted .rayconfig backup in Raycast
# Raycast → Settings → Advanced → Import

# 9. Start the rex-tab-status listener (Rex must be running). init.lua and
#    tab-status.lua are already tracked; this adds the launchd agent and
#    refreshes both files in place (no diff if nothing changed upstream).
#    Install Node via nvm and Gemini CLI first so it also adds the Gemini hooks.
npm install -g @google/gemini-cli
curl -fsSL https://raw.githubusercontent.com/mvwi/rex-tab-status/v2/install.sh | sh -s -- --key ctrl+cmd+u
```

### Language toolchains

Rust is managed with `rustup`, which is the upstream-recommended installer,
rather than Homebrew's versioned `rust` formula:

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
rustup default stable
rustup component add rustfmt clippy rust-analyzer rust-src
brew install cargo-nextest
```

Install the other toolchains needed for current projects:

```bash
brew install go uv pnpm openjdk@21
```

Node is currently managed outside Homebrew with `nvm`; install the current LTS
release through `nvm` before running `pnpm`. Avoid installing a second Node
version manager unless intentionally migrating away from `nvm`.

Use one Java distribution. This setup standardizes on Homebrew's `openjdk@21`;
do not also install Temurin unless a project specifically requires it.

### Optional workstation packages

These are installed on the current Mac but are workload-specific rather than
required by the dotfiles:

```bash
# Containers, Kubernetes, and cloud tooling
brew install docker kubernetes-cli helm kubie derailed/k9s/k9s awscli
brew install --cask gcloud-cli

# Other GUI/developer applications present on the current Mac
brew install --cask google-chrome claude-code@latest
```

That's it — Fish, Starship, `git`, `jj`, and Ghostty are configured the
moment their symlinks exist. `.gitignore` keeps the plugin/runtime files those
tools write back (fisher plugins, `jj/repos/`, nvim data) out of version
control.

## Remote Linux machines

To make a devbox or VM feel like the Mac (fish, Starship, jj, nvim with the
same plugins, fzf, zoxide, eza, bat, rg, fd, direnv, dust, bottom), run this
from the Mac:

```bash
bin/provision-remote SSH_TARGET    # an ~/.ssh/config alias or user@host
```

It's safe to run again, and it's the way to refresh a box after changing the
dotfiles. It needs Linux (arm64 or x86-64), `curl`, and ssh access that doesn't
prompt.

What it does:

- Copies only the files version control tracks to `~/.dotfiles` on the
  remote, so ignored credentials and app state never leave the Mac. It uses
  plain ssh with agent and X11 forwarding off.
- Runs `remote/setup.sh` there:
  - installs [mise](https://mise.jdx.dev) at a pinned version and SHA-256
  - installs the tools in `remote/mise.toml`, pinned and checksum-locked by
    `remote/mise.lock`
  - installs git from apt if it's missing and sudo needs no password
  - symlinks the fish, Starship, jj, nvim, and mise config
  - restores nvim plugins from `lazy-lock.json`
- Keeps bash as the login shell, so scripts, `bash -lc`, Mutagen, and
  `ssh host cmd` behave as before. Interactive shells switch to fish from
  `~/.bashrc`. Set `NO_FISH=1` to stay in bash.
- Turns off git and jj commit signing on the remote. The GPG private key stays
  on the Mac; never copy it or forward gpg-agent to a shared machine.
- Moves anything it would replace to `~/.dotfiles-backup/` instead of
  deleting it.

To bump a tool, see the comment at the top of `remote/mise.toml`. To bump
mise itself:

1. Download `SHASUMS256.asc` for the new release.
2. Verify its signature against the mise release key
   `24853EC9F655CE80B48E6C3A8B81C9D17413A06D`.
3. Update `MISE_VERSION` and the two hashes in `remote/setup.sh`.

## Per-tool notes

### Fish (`.config/fish/`)

Tracked **lockfile-only**: `config.fish` and `fish_plugins`. Everything else
under `functions/`, `conf.d/`, `completions/`, and `themes/` is installed by
[fisher](https://github.com/jorgebucaran/fisher) and is gitignored
(re-downloadable).

Starship is installed with Homebrew, initialized by `config.fish`, and
configured by `.config/starship.toml`.

Plugins pulled in via `fish_plugins`: `fisher`, `patrickf1/fzf.fish`,
`catppuccin/fish` (theme), `jhillyerd/plugin-git`, `kapsmudit/plugin-jj`.

`config.fish` sets up zoxide, option-key word navigation, an `Opt+Y` file
preview (path under the cursor, shown with `bat`), and abbreviations (`vim→nvim`, `ls→eza`, `cat→bat`,
`cd→z`, `grep→rg`, plus `cargo nextest` and `kubectl` shortcuts).

### jj + git (`.config/jj/config.toml`, `.gitconfig`)

`jj/config.toml` holds identity, GPG commit signing, and a `wa` alias for
workspace-add. Per-repo state under `.config/jj/repos/` is gitignored.
`.gitconfig` configures identity and GPG signing (`signingkey` is a public key
ID, safe to commit).

### Neovim (`.config/nvim/`) — LazyVim

Standard [LazyVim](https://www.lazyvim.org/) layout: `lua/config/` for core
settings, `lua/plugins/` for plugin specs (gruvbox, multicursor, obsidian,
smart-splits, ...). `lazy-lock.json` pins versions; plugin data lives in
`~/.local/share/nvim/` (outside this repo).

**LazyVim extras enabled** (in `lazyvim.json`):

| Category | Extra                | What it adds                          |
| -------- | -------------------- | ------------------------------------- |
| AI       | `ai.claudecode`      | Claude Code integration               |
| Coding   | `coding.mini-surround` | Surround text objects (`gsa`/`gsd`/`gsr`) |
| Editor   | `editor.dial`        | Smart increment/decrement (`<C-a>/<C-x>`) |
| Editor   | `editor.fzf`         | fzf-lua as the fuzzy finder           |
| Editor   | `editor.inc-rename`  | Incremental LSP rename with live preview |
| Editor   | `editor.snacks_picker` | snacks.nvim picker                  |
| Lang     | `lang.go`            | Go (gopls, formatting, DAP)           |
| Lang     | `lang.java`          | Java (jdtls)                          |
| Lang     | `lang.json`          | JSON schemas + LSP                    |
| Lang     | `lang.markdown`      | Markdown tooling                      |
| Lang     | `lang.python`        | Python (pyright/ruff, DAP)            |
| Lang     | `lang.rust`          | Rust (rust-analyzer, crates)          |
| Lang     | `lang.sql`           | SQL LSP + formatting                  |
| Lang     | `lang.toml`          | TOML LSP                              |
| Lang     | `lang.typescript`    | TypeScript/JavaScript                 |
| Lang     | `lang.yaml`          | YAML schemas + LSP                    |
| Test     | `test.core`          | neotest test runner                   |
| Util     | `util.dot`           | Dotfiles editing helpers              |
| Util     | `util.octo`          | GitHub issues/PRs via octo.nvim       |

Manage these with `:LazyExtras` inside Neovim.

gruvbox runs with `transparent_mode = true`, so Rex's transparent background
shows through. `Opt+h/j/k/l` (move) and `Opt+Shift+h/j/k/l` (resize) go
through [smart-splits.nvim](https://github.com/smart-splits-nvim/smart-splits.nvim)
with the [Rex backend](https://github.com/rawnly/smart-splits-backend-rex), so
Neovim splits and Rex panes behave as one grid. The maps are set on `VeryLazy`
so they win over LazyVim's `Opt+j/k` line moves (visual-mode `Opt+j/k` still
moves selections).

### Ghostty (`.config/ghostty/`)

Fira Code Mono, size 12, `copy-on-select`, `macos-option-as-alt`. Extra themes
are listed as commented-out lines to switch between. Custom shaders live in
`.config/ghostty/shaders/` and are included automatically by the directory
symlink; the active shader is selected with `custom-shader` in `config`.

### Rex (`.config/rex/init.lua`)

[Rex](https://www.superlogical.com/rex) handles sessions, tabs, and panes.
`init.lua` adds a small set of bindings on top of Rex's defaults. The modifiers
are variables at the top (`SPLIT = "cmd"`, `NAV = "alt"`), so a whole group can
be moved by changing one line. Rex doesn't watch the file: run
`rex config check && rex config reload` after editing.

| Keys | Action |
| ---- | ------ |
| `Cmd+R` / `Cmd+L` / `Cmd+U` / `Cmd+D` | Split right / left / up / down |
| `Opt+H/J/K/L` | Focus pane in a direction (crosses into Neovim splits) |
| `Opt+Shift+H/J/K/L` | Resize pane, 5% per press (Neovim splits too) |
| `Opt+I` / `Opt+O` | Move tab backward / forward |
| `Opt+R` / `Opt+Shift+R` | Rename tab / session |
| `Cmd+Z` | Toggle a persistent floating scratch shell (one per tab) |
| `Ctrl+Cmd+T` | New agent tab: `claude` left, shell right, in the focused pane's directory |
| `Ctrl+Cmd+U` | Toggle Tab Seen (rex-tab-status) |

`Opt+hjkl` use the actions from smart-splits-backend-rex, loaded from its
lazy.nvim checkout (`~/.local/share/nvim/lazy/`); if it isn't installed they
fall back to plain Rex focus/resize. Open Neovim once on a new machine first.

#### rex-tab-status (`.config/rex/tab-status.lua`)

[rex-tab-status](https://github.com/mvwi/rex-tab-status) prefixes each tab name
with the most urgent agent state in it: ⏳ working, ✋ needs approval,
❓ question, 🔑 login, ❌ failed, ✅ finished and unseen. Claude Code, Codex
and OpenCode report state natively; Gemini CLI uses a Gemini extension
(`~/.gemini/extensions/rex-tab-status`) that its installer adds.

The block between the `-- rex-tab-status: begin/end` markers at the bottom of
`init.lua` is managed by its installer, so don't hand-edit it. Pieces that live
outside this repo, and that step 9 of the setup recreates:

- launchd agent `io.github.mvwi.rex-tab-status`
  (`~/Library/LaunchAgents/`), which runs `rex do tab-status.lua --all`
- seen state and log in `~/.local/state/rex/tab-status.{json,log}`
- the Gemini extension

The default `Cmd+U` key clashes with split-up here, hence `--key ctrl+cmd+u`.
Check it's healthy with
`launchctl print gui/$(id -u)/io.github.mvwi.rex-tab-status | grep state`.
After editing the emoji tables in `tab-status.lua`, run `rex config reload` and
`launchctl kickstart -k gui/$(id -u)/io.github.mvwi.rex-tab-status`. Remove it
all with the same `curl … | sh -s -- --uninstall` (this also strips the
`init.lua` block and deletes `tab-status.lua`, so commit afterward).

Useful Rex defaults that are left as-is:

| Keys | Action |
| ---- | ------ |
| `Cmd+P` | Go to anything (panes, tabs, sessions) |
| `Cmd+K` | Switch session |
| `Shift+Cmd+P` | Command palette (every action, plus rebinding with `Cmd+Return`) |
| `Opt+Cmd+Arrows`, `Cmd+]` / `Cmd+[` | Focus pane by direction / in order |
| `Shift+Cmd+Enter` | Zoom pane |
| `Cmd+T`, `Cmd+1-9` | New tab, go to tab |
| `Cmd+W` / `Shift+Cmd+T` | Close / reopen pane |
| `Cmd+Y` | Quick Look file paths and links on screen |

### Keyboard

The current keyboard is a **ZSA Voyager**. Its personalized keymap is published
in [Oryx](https://configure.zsa.io/voyager/layouts/ZGdl5/latest/0).

### K9s (`.config/k9s/`)

Fish sets `K9S_CONFIG_DIR=~/.config/k9s`, overriding K9s's macOS default under
`~/Library/Application Support`. The global config and skins are tracked;
runtime files generated alongside them are ignored.

### Raycast

Raycast state is intentionally not symlinked or committed. Its local config
contains access tokens, and installed Store extensions are generated runtime
data. Before migrating devices, use **Export Settings & Data** in Raycast
Settings → Advanced and save the encrypted `.rayconfig` backup somewhere
secure. On the new device, install Raycast and import that backup; it restores
installed Store extensions, hotkeys, aliases, preferences, and other selected
Raycast data.

### Agent instructions (`.config/agents/AGENTS.md`)

One file holds the global instructions for Claude Code, Codex and Antigravity.
Each reads it through its own link (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`,
`~/.gemini/AGENTS.md`), so edit it here only. It has its own folder because
these agents also load an `AGENTS.md` from the folder they start in: directly
under `~/.config` it was loaded twice in sessions started there. The lessons
log it keeps, `~/notes/lessons.md`, is not tracked.

### Claude and Codex skills

User-authored skills are tracked under `.claude/skills/` and `.codex/skills/`
and linked individually during setup. Codex's `.system` skills and all other
Claude/Codex application state are intentionally excluded because they are
managed by the applications and may contain credentials or session data.

### Pi

Pi stores global state under `~/.pi/agent/`. Package declarations are recorded
in `settings.json`, while downloaded npm packages live under
`~/.pi/agent/npm/`. Use `pi list` to see packages registered in settings and
inspect `~/.pi/agent/npm/package.json` to see their resolved npm dependencies.

Do not track `~/.pi`: it also contains `auth.json`, session history, model
caches, and generated package data. The fresh-machine setup above is the
portable package manifest; add another `pi install <source>` line there whenever
you adopt a new global Pi package. Use `pi install -l <source>` only when a
package belongs to one project, since that writes the declaration to the
project's `.pi/settings.json` instead.

## Updating & installing

Because everything is symlinked, edits are live immediately — edit the files in
this repo (or in `~/.config/...`, same thing) and commit.

```bash
# Fetch and start a new working change on the latest main
cd ~/.dotfiles
jj git fetch
jj new main@origin

# Save local changes back
jj commit -m "Update <tool> config"
jj bookmark set main -r @-
jj git push -b main

# Update fish plugins (after editing fish_plugins)
fisher update

# Update Neovim plugins, then commit the refreshed lockfile
nvim +"Lazy sync" +qa
jj commit -m "nvim: bump plugins"
jj bookmark set main -r @-
jj git push -b main

```

## What's intentionally not tracked

- Fisher-installed fish files (reinstall with `fisher update`)
- Neovim plugin data (`~/.local/share/nvim/`)
- jj per-repo state (`.config/jj/repos/`)
- Raycast runtime data and access tokens (migrate with encrypted export/import)
- Secrets / auth tokens (gh stores its token in the system keychain)

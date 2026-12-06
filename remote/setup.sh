#!/usr/bin/env bash
# Personalize a remote Linux machine from a copy of these dotfiles.
#
# Run on the remote machine by bin/provision-remote, from ~/.dotfiles. Safe to
# run again. Everything is installed for the current user only; the one
# exception is git, installed from Debian's signed apt repository with
# non-interactive sudo when git is missing.
#
# Security notes:
# - mise is downloaded at a pinned version and checked against a pinned
#   SHA-256. Those hashes come from the release's SHASUMS256.asc, whose
#   signature was verified against the mise release key
#   24853EC9F655CE80B48E6C3A8B81C9D17413A06D. Re-verify when bumping.
# - Tools are pinned in remote/mise.toml, and remote/mise.lock pins each
#   download URL and SHA-256. mise installs only what the lockfile allows.
# - No keys or credentials are copied. Commit signing is disabled here instead.

set -euo pipefail

DOTFILES="$HOME/.dotfiles"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%dT%H%M%S)"
LOCAL_BIN="$HOME/.local/bin"
MISE_VERSION="v2026.12.4"

say() { printf '==> %s\n' "$*"; }

case "$(uname -s)-$(uname -m)" in
Linux-aarch64 | Linux-arm64)
	mise_arch=arm64
	mise_sha=53ba2d5404d24c1550c00c6d86efee3e584cdf8290cbd0457047444e140ed03a
	;;
Linux-x86_64)
	mise_arch=x64
	mise_sha=6f3fd79e95ef42069f7e4b0508a2d41d4f881ed5249b4d8dd9e26330310c828b
	;;
*)
	echo "unsupported platform: $(uname -s) $(uname -m)" >&2
	exit 1
	;;
esac

[ -f "$DOTFILES/remote/mise.toml" ] || {
	echo "expected dotfiles at $DOTFILES" >&2
	exit 1
}

mkdir -p "$LOCAL_BIN" "$HOME/.config"

# --- mise -------------------------------------------------------------------
if [ "$("$LOCAL_BIN/mise" --version 2>/dev/null | cut -d' ' -f1)" != "${MISE_VERSION#v}" ]; then
	say "installing mise $MISE_VERSION"
	tmp=$(mktemp -d)
	trap 'rm -rf "$tmp"' EXIT
	curl -fsSL --proto '=https' --tlsv1.2 -o "$tmp/mise.tgz" \
		"https://github.com/jdx/mise/releases/download/$MISE_VERSION/mise-$MISE_VERSION-linux-$mise_arch.tar.gz"
	echo "$mise_sha  $tmp/mise.tgz" | sha256sum -c --quiet -
	tar -xzf "$tmp/mise.tgz" -C "$tmp"
	install -m 755 "$tmp/mise/bin/mise" "$LOCAL_BIN/mise"
else
	say "mise $MISE_VERSION already installed"
fi

# --- git (needed by jj colocation, nvim plugin manager) ------------------------
if ! command -v git >/dev/null 2>&1; then
	if sudo -n true 2>/dev/null; then
		say "installing git from apt"
		sudo -n apt-get update -qq
		sudo -n env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git
	else
		say "git is missing and sudo needs a password; install git manually"
	fi
fi

# --- link config --------------------------------------------------------------
# Link $1 (in the dotfiles) to $2. Anything already at $2 that isn't our link is
# moved to the backup directory, never deleted.
link() {
	local src="$DOTFILES/$1" dst="$2"
	if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
		return
	fi
	if [ -e "$dst" ] || [ -L "$dst" ]; then
		mkdir -p "$BACKUP"
		say "backing up $dst to $BACKUP"
		mv "$dst" "$BACKUP/"
	fi
	mkdir -p "$(dirname "$dst")"
	ln -s "$src" "$dst"
}

say "linking config"
link .config/fish "$HOME/.config/fish"
link .config/starship.toml "$HOME/.config/starship.toml"
link .config/nvim "$HOME/.config/nvim"
link .config/jj/config.toml "$HOME/.config/jj/config.toml"
link remote/mise.toml "$HOME/.config/mise/config.toml"
link remote/mise.lock "$HOME/.config/mise/mise.lock"

# Machine-local overrides: the signing key stays on the user's own computer.
mkdir -p "$HOME/.config/jj/conf.d"
cat >"$HOME/.config/jj/conf.d/remote.toml" <<'EOF'
# Written by ~/.dotfiles/remote/setup.sh. The signing key isn't on this machine.
[signing]
behavior = "drop"
EOF

GITCONFIG_MARKER="# Managed by ~/.dotfiles/remote/setup.sh"
if [ -e "$HOME/.gitconfig" ] && ! grep -qF "$GITCONFIG_MARKER" "$HOME/.gitconfig"; then
	mkdir -p "$BACKUP"
	say "backing up ~/.gitconfig to $BACKUP"
	mv "$HOME/.gitconfig" "$BACKUP/"
fi
cat >"$HOME/.gitconfig" <<EOF
$GITCONFIG_MARKER
[include]
	path = $DOTFILES/.gitconfig
# The signing key isn't on this machine.
[commit]
	gpgsign = false
[tag]
	gpgsign = false
EOF

# --- tools ------------------------------------------------------------------------
say "installing tools with mise"
(cd "$HOME" && "$LOCAL_BIN/mise" install --yes)

# --- bash: PATH for every shell, fish for interactive ones ------------------------
BASHRC_BEGIN="# >>> dotfiles remote >>>"
BASHRC_END="# <<< dotfiles remote <<<"
for rc in "$HOME/.profile" "$HOME/.bashrc"; do
	if [ -f "$rc" ]; then
		# Drop an earlier copy of the block so it's always current.
		sed -i "/^$BASHRC_BEGIN\$/,/^$BASHRC_END\$/d" "$rc"
	fi
done
PATH_BLOCK='case ":$PATH:" in *":$HOME/.local/share/mise/shims:"*) ;; *)
	export PATH="$HOME/.local/bin:$HOME/.local/share/mise/shims:$PATH" ;;
esac'
# Login shells, including the `bash -lc` commands agents run, read ~/.profile.
# Debian's ~/.bashrc returns early for non-interactive shells, so PATH can't
# live only there.
cat >>"$HOME/.profile" <<EOF
$BASHRC_BEGIN
# Written by ~/.dotfiles/remote/setup.sh; edits between the markers are replaced.
$PATH_BLOCK
$BASHRC_END
EOF
cat >>"$HOME/.bashrc" <<EOF
$BASHRC_BEGIN
# Written by ~/.dotfiles/remote/setup.sh; edits between the markers are replaced.
$PATH_BLOCK
EOF
cat >>"$HOME/.bashrc" <<'EOF'
# Interactive shells switch to fish. Scripts, `bash -c`, and ssh commands stay
# in bash. Set NO_FISH=1 to stay in bash, or run `bash` from fish (the
# DOTFILES_IN_FISH guard keeps it from bouncing back).
if [[ $- == *i* && -z ${NO_FISH-} && -z ${DOTFILES_IN_FISH-} ]] && command -v fish >/dev/null 2>&1; then
	export DOTFILES_IN_FISH=1
	exec fish
fi
# <<< dotfiles remote <<<
EOF

# --- nvim plugins, at the commits pinned in lazy-lock.json ----------------------
if command -v git >/dev/null 2>&1; then
	say "restoring nvim plugins from lazy-lock.json"
	PATH="$LOCAL_BIN:$HOME/.local/share/mise/shims:$PATH" \
		nvim --headless "+Lazy! restore" +qa >/dev/null 2>&1 ||
		say "nvim plugin restore reported errors; open nvim and run :Lazy"
fi

say "done. Open a new shell to get fish."

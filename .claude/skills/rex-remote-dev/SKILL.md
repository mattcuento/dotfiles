---
name: rex-remote-dev
description: Work on remote machines (devboxes, cloud VMs, build or benchmark servers) through Rex hosts. Use when running builds, tests, benchmarks, profiling, or shells on another machine; keeping long jobs alive across laptop sleep or disconnects; adding a new machine as a Rex host or installing Rex on it; checking why a host doesn't answer; copying files to or from a remote machine; or forwarding a remote port. Builds on the `rex` skill's command reference.
---

# Remote development with Rex

A Rex **host** is another machine running a Rex server. With `rex -S HOST ...` you can create sessions, run commands, read output, wait for exit status, copy files, and forward ports on it. A job started in a session on the host keeps running when this machine sleeps or disconnects, and the user can open that session from any Rex app connected to the host.

Load the `rex` skill (or run `rex skill show`) for the general command reference. This skill covers the workflow for doing real work on a remote machine.

Placeholders below:

- `HOST` is the machine's Rex host label, as `rex hosts` lists it.
- `ALIAS` is its ssh name: a `~/.ssh/config` alias or `user@hostname`.
- `REMOTE_HOME` is its absolute home directory, such as `/home/alice`.

## Find the machine

```sh
rex hosts                 # labels and endpoints
rex hosts check --json    # which ones answer right now, with a detail when they don't
```

- Pass `-S` the host's **full label**, before the command. A partial label doesn't match.
- If the user names a machine that isn't a host, or several labels could match, ask. Don't guess, and don't run the work on this machine instead.
- Several labels can point at the same endpoint. Use the one the user uses.

## Add a new machine

Do these in order, and get the user's OK before anything that changes the remote machine.

1. **Make plain ssh work first.** Rex uses the user's own `ssh`, `~/.ssh/config`, keys, agent, and `known_hosts`. Commands run without a terminal, so ssh can't ask for a password, a key passphrase, or whether to trust a new host key. Check with:

   ```sh
   ssh -o BatchMode=yes -o ConnectTimeout=8 ALIAS true
   ```

   If it fails, ask the user to run `ssh ALIAS` once in their own terminal, or to add the key to their agent with `ssh-add`, then retry.

2. **Add it as a host:**

   ```sh
   rex hosts add LABEL ssh://ALIAS
   rex hosts check --json
   ```

   A `reachable` status means a Rex server answered. If the detail says there's no Rex server, or `rex` isn't found on the host, Rex isn't set up there yet.

3. **Install Rex on it if needed.** Remote install supports Linux with systemd, needs no root, and starts the server at boot. Ask the user first, because it changes their machine:

   ```sh
   rex server install --label LABEL ssh://ALIAS          # asks before each step; needs a TTY
   rex server install --label LABEL --yes ssh://ALIAS    # only after the user agreed to the install
   ```

   `--label` also adds the host, so step 2 isn't needed. On macOS or other systems, point the user to the Rex installation docs instead.

4. **Verify with a throwaway session**, then remove it:

   ```sh
   s=$(rex -S LABEL new smoke --json | jq -er '.session_id')
   rex -S LABEL run -s "$s" --keep-open --focus=false --wait --json -- sh -c 'hostname; uname -m; nproc'
   # capture the new block, then:
   rex -S LABEL kill "$s"
   ```

5. **Personalize it, if the user has a way to.** A fresh machine has none of the user's shell, prompt, tools, or config, so its terminals won't look or behave like their local ones. If the user has a provisioning script (look in their dotfiles, for example `bin/provision-remote`, or ask), offer to run it, and run it only after they agree. Commit-signing keys and other credentials stay on the user's machine. Don't copy them or forward gpg-agent to the remote; turn signing off there instead.

To drop a machine, run `rex hosts remove LABEL`. It removes only the entry; nothing on the machine changes.

### Keep agents' commands in bash

If a remote machine opens fish (or another non-POSIX shell) for interactive terminals, keep bash as the login shell and switch to fish only for interactive shells, for example with `exec fish` from `~/.bashrc`. Then `bash -lc`, `ssh host cmd`, sync tools, and project scripts keep working. Commands in this skill call `bash -lc` explicitly for the same reason. Login shells read `~/.profile`, and Debian's `~/.bashrc` returns early for non-interactive shells. So tool paths a command needs must be set in `~/.profile`, not only in `~/.bashrc`.

### Machines whose address changes

Cloud VMs often get a new external IP when they restart. A `~/.ssh/config` alias pinned to the old IP, and therefore the Rex host, stops answering. `rex hosts check` then shows an `ssh:` detail such as a timeout or a host key mismatch. The fix is to refresh the alias with the provider's tool, for example `gcloud compute config-ssh`. Ask before running it, because it rewrites the user's ssh config. Then run `rex hosts check` again.

## Where work goes: a session on the host

A Rex session lives on one server. A pane in the user's local session runs on this machine, so remote work goes in a session on the host.

- **Spin up a new host session for each task or side task.** Label it after the work, for example the local task session's label (`rex session inspect --json | jq -r .label`) or a short description of the side task. Reuse a session only for more runs of the same task, adding a tab per job.
- **Don't put remote panes in the user's local session,** and don't open local `ssh` panes for remote work. Those die with this machine's connection.
- **Tell the user the session exists:** host, session label, and tab labels. Don't switch their Rex app to it unless they ask. `rex -S HOST -C CLIENT do session.select ...` takes over their screen.
- **Never close or type into panes you didn't create.** Other sessions on the host belong to the user.
- **Quick read-only checks you only need the answer to** (does a file exist, what's `nproc`) need no session: `ssh ALIAS 'cmd'` from your own shell.

```sh
host_session=$(rex -S HOST new "LABEL" --window shell --json | jq -er '.session_id')
rex -S HOST ls --json | jq -r '.sessions[] | "\(.session_id) \(.label)"'    # find an existing one
```

The initial tab is an interactive shell in the home directory, ready for the user.

## Run commands on the host

Remote terminals start in the home directory with the login environment only. Interactive startup files such as `~/.bashrc` aren't read, so tools added there, like `~/.cargo/env` or nvm, may be missing. Put the setup in the command:

```sh
PREAMBLE='cd ~/project && source ~/.cargo/env'     # whatever the project needs
```

- **`-c` needs an absolute path on the host.** Rex doesn't expand `~`, and a directory that doesn't resolve silently starts the terminal in home. Use `-c REMOTE_HOME/project`, or `cd` inside the command.
- **Use paths and programs that exist on the host.** Nothing from this machine carries over, `$REX_BLOCK` is ignored with `-S`, and `localhost` means the host.

### Long jobs: builds, benchmarks, profiling

Always write a log file on the host. A pane keeps only about 64 MiB of scrollback.

```sh
run_id="build-$(date +%Y%m%dT%H%M%S)"
remote_log="~/rex-logs/$run_id.log"
created=$(rex -S HOST run -s "$host_session" --label "$run_id" --keep-open --focus=false --json \
  -- bash -lc "set -o pipefail; mkdir -p ~/rex-logs; { $PREAMBLE && COMMAND; } 2>&1 | tee $remote_log")
job_block=$(printf '%s' "$created" | jq -er '.block_ids[0]')
```

- **Keep the braces.** Without them, only the last command of an `&&` chain reaches the log.
- **Keep `pipefail`.** Without it, `tee` hides a failing command's exit status.
- **Never interpolate untrusted text** into the `bash -lc` string.
- **`--keep-open`** leaves the output visible after the job ends.

Follow the job without blocking the conversation:

```sh
rex -S HOST wait -s "$host_session" "$job_block" --json             # run in the background if your harness can; returns the job's exit status
rex -S HOST wait -s "$host_session" "$job_block" --for 30s --json   # or poll
rex -S HOST capture -s "$host_session" -b "$job_block" --trim | tail -n 50
rex -S HOST block call -s "$host_session" -b "$job_block" process   # is it running? last_exit?
```

A `--for` timeout says nothing about success, so read `last_exit`. After a disconnect or timeout, check the session before starting the job again, because it is probably still running.

When the job ends, copy the log back and report both paths:

```sh
rex cp "HOST:rex-logs/$run_id.log" /tmp/
```

Leave job panes open so the user can scroll them. Close a pane, or the session with `rex -S HOST kill "$host_session"`, only when the user asks or agrees.

### Short commands whose result you need

```sh
rex -S HOST run -s "$host_session" --label check --keep-open --focus=false --json --wait \
  -- bash -lc "$PREAMBLE && COMMAND"
rex -S HOST capture -s "$host_session" -b "$block" --trim
rex -S HOST block close -s "$host_session" "$block"
```

Or skip the pane: `ssh ALIAS "$PREAMBLE && COMMAND"`.

### Side-by-side panes on the host

Split beside a job in the host session for a monitor or profiler, such as `htop`, `perf`, or a log tail:

```sh
rex -S HOST split -s "$host_session" -b "$job_block" --split=right --ratio 40 --label monitor --focus=false --json -- htop
```

## Shared-machine hygiene

- **Run one measurement at a time.** Panes make it easy to start several benchmarks at once, but jobs on one machine share CPU, memory bandwidth, disk, and caches, which skews every result. A build counts as load too. Before starting a measured run, list the session's blocks (`rex -S HOST block ls -s "$host_session" --json`) and confirm none is still running.
- **Build and run on the host.** Don't build here and copy binaries across, because architectures and libraries may differ.
- **Record the machine:** `uname -m`, CPU model, core count, and instance type, whenever results may be compared across machines.

## Files and ports

- **Copy with `rex cp`.** Exactly one side is on the host. Host paths start from home unless they're absolute. Quote patterns meant for the host:

  ```sh
  rex cp report.json HOST:results/
  rex cp -r 'HOST:profiles/run1' ./
  rex cp 'HOST:rex-logs/*.log' /tmp/
  ```

  A copy overwrites without asking, so check the destination first. `rex cp` needs a session on the host and uses one that exists. Pass `--progress` for large copies.
- **Reach a server running on the host:**

  ```sh
  rex -S HOST forward open --url-only "$server_block"
  ```

  This prints a local URL. A forward runs until stopped, so run it in the background, and close it with `rex forward close` when done.

## Getting code onto the host

Rex doesn't sync source. Use a sync tool such as Mutagen, or git, and keep these rules:

- **Record the revision locally,** before running anything. Sync tools usually exclude VCS metadata, so the remote tree can't say which commit it holds.
- **Flush the sync first** (for example `mutagen sync flush SESSION`). Don't run anything while the sync is in conflict.
- **Write artifacts and logs outside synced trees,** or the sync copies them back to the user's machine.
- **Use one remote tree per revision** when comparing revisions, so builds don't share an output directory.

## Machine lifecycle

Starting, stopping, creating, and deleting machines usually goes through the provider's CLI or project scripts that run on **this** machine, not through Rex.

- **Run lifecycle commands that prompt** (host key trust, delete confirmation) in a new local Rex session with a TTY, not in your own shell. Tell the user it needs their input:

  ```sh
  rex new machine-lifecycle -c "$PWD" --keep-open --json -- sh -c 'exec ./scripts/start-vm.sh'
  ```

- **Don't create, stop, delete, or resize a machine** unless the user asked. Treat delete as destructive.
- **Stopping a machine ends every Rex session and job on it.** Say so when suggesting a shutdown.

## When the host doesn't answer

Read the detail from `rex hosts check --json`:

| Detail | Likely cause | What to offer |
| --- | --- | --- |
| Starts with `ssh:`, such as a timeout or refused connection | Machine stopped, or its address changed | Start it, or refresh the ssh alias |
| `ssh:` host key mismatch | New machine or new IP at the same name | Have the user verify the key and update `known_hosts` |
| No Rex server, or `rex` not found | Rex not installed or not running | `rex server install` |

Report what you found and ask how to proceed. Don't fall back to plain ssh, provider CLIs, or this machine without asking.

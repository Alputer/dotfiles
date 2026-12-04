# Dotfiles

Fresh-machine macOS setup: dotfile symlinks, Homebrew packages, and CLI/language
tool versions, all declared in `mise/mise.toml`.

The previous Nix/nix-darwin configuration is preserved under `archive/nix/`.

## Prerequisites

- macOS (Apple Silicon)
- Terminal with network access

Homebrew is not required: `mise bootstrap` pours formulae and casks directly.

## 1. mise, mas, Xcode and App Store apps

```bash
curl https://mise.run | sh
export PATH="$HOME/.local/bin:$PATH"   # for this shell
curl -fsSL https://opencode.ai/v2/install | bash # opencode v2 is not in registries of mise/brew
# Install Xcode manually, Xcode is necessary for system tools. e.g git comes with xcode.
# We can also install these tools with `xcode-select --install` command but need to install Xcode anyways.
```

Installs to `~/.local/bin`, which `zsh/.zshenv` already puts on `PATH`.

## 2. Bootstrap

```bash
mise bootstrap --from https://github.com/Alputer/dotfiles.git --from-dir ~/dotfiles/mise
```

Clones the repo and applies everything: links dotfiles (including `~/.ssh/config`
and `~/.ssh/known_hosts`), installs packages and casks, writes macOS preferences,
, runs the `bootstrap` task, then installs `[tools]`. Prompts for `sudo` on the
system-level steps.

- `--from-dir` places the checkout at `~/dotfiles`, where `[dotfiles]` expects it.
- Use the HTTPS URL; a fresh machine has no SSH keys yet (step 3).
- Add `--dry-run` to preview, `--yes` to run unattended.
- A real file where a link belongs is refused; use `--force-dotfiles` to replace it.

## 3. SSH with Bitwarden

Enable **SSH agent** in the Bitwarden desktop app under *Settings → Enable SSH agent*.
`zsh/.zshenv` points SSH tools at Bitwarden's agent socket, and `git/.gitconfig`
uses that agent to sign commits with SSH. SSH host settings are in
`ssh/config`; its `IdentityAgent` setting selects the Bitwarden socket. (This
actually overrides `SSH_AUTH_SOCK` variable.)
Private and public key pairs are stored in Bitwarden. Copies of the public keys
also live in `ssh` as `IdentityFile` selectors, so each host can use its
matching key while the private keys remain in Bitwarden. Unfortunately, Bitwarden
doesn't have a host-based key selector.

### Checking SSH connections

Run the checks for personal GitHub and the Hetzner boxes:

```bash
ssh -T git@github.com; ssh hetzner-server 'hostname; whoami'; ssh hetzner-livekit 'hostname; whoami'
```

## 4. Switch the checkout to SSH

Step 2 cloned over HTTPS because a fresh machine has no SSH keys yet. Now that
the agent is verified (step 3), replace the checkout with an SSH clone so `push`
and `pull` use the agent and no credentials are stored on disk.

```bash
echo "$SSH_AUTH_SOCK"       # must be ~/.bitwarden-ssh-agent.sock, not the system agent
ssh-add -L                 # public keys that agent holds; empty means it is locked
ssh -vT git@github.com      # greets you by username, exit code 1 on success
```

Then clone:

```bash
rm -rf ~/dotfiles && git clone git@github.com:Alputer/dotfiles.git ~/dotfiles
```

Re-link the symlinks into the new checkout (`rm -rf` left them dangling):

```bash
mise bootstrap
```

After this, use `mise bootstrap` — not `--from` — for future runs, since `--from`
requires `origin` to match the requested URL.

## 5. Configure fnox's secure age key

Generate a Secure Enclave age key protected by any available biometric method:

```bash
age-plugin-se keygen --access-control=any-biometry -o ~/.config/fnox/age-se.txt
```

In `~/.config/fnox/config.toml` (the linked `fnox/config.toml` in this repo),
set the `sync-age` provider to the public recipient printed by `keygen` and the
private key file you just created:

```toml
[providers.sync-age]
type = "age"
recipients = ["age1se1..."] # Replace with the public recipient from keygen
key_file = "~/.config/fnox/age-se.txt"
```

Unlock Bitwarden and sync the local secrets file with this provider:

```bash
export BW_SESSION="$(bw unlock --raw)"
fnox sync --provider sync-age --local-file --force
```

## 6. Kanata

See [Setting Up Kanata with Karabiner-DriverKit-VirtualHIDDevice on macOS](https://dev.to/the_lazy_/setting-up-kanata-with-karabiner-driverkit-virtualhiddevice-on-macos-1o47).

Restart the daemon after editing `kanata.kbd`, and after any Bluetooth keyboard
connects post-boot (it may miss devices that appear after starting):

```bash
sudo launchctl kickstart -k system/com.kanata.daemon
```

## Keybindings

### AeroSpace (window manager)

| Action | Keys |
|--------|------|
| Focus window left / down / up / right | `alt + h / j / k / l` |
| Move window left / down / up / right (swap) | `alt + shift + h / j / k / l` |
| Join with neighbor window | `alt + ctrl + h / j / k / l` |
| Enter resize mode | `alt + r` |
| Resize in resize mode (width / height) | `h / l` / `j / k` |
| Leave resize mode | `esc` or `enter` |
| Switch workspace 1–5 | `alt + 1..5` |
| Move window to workspace 1–5 | `alt + shift + 1..5` |

### herdr (terminal multiplexer)

The prefix is `ctrl + space`.

| Action | Keys |
|--------|------|
| Focus pane left / down / up / right | `prefix + h / j / k / l` (default) |
| Move (swap) pane left / down / up / right | `prefix + shift + h / j / k / l` (default) |
| Resize mode | `prefix + r` (default) |
| Fullscreen (zoom) pane | `prefix + z` (default) |
| Split pane side by side / stacked | `prefix + v` / `prefix + -` |

## Managed settings

| Package     | Links into                       |
|-------------|----------------------------------|
| `aerospace`  | `~/.config/aerospace`            |
| `borders`    | `~/.config/borders`              |
| `ghostty`    | `~/.config/ghostty`              |
| `git`        | `~/.gitconfig`                   |
| `kanata`     | `~/.config/kanata`               |
| `mise`       | `~/.config/mise.toml`, `~/.config/mise.lock` |
| `nvim`       | `~/.config/nvim`                 |
| `sketchybar` | `~/.config/sketchybar`           |
| `ssh`        | `~/.ssh/config`, `~/.ssh/known_hosts` |
| `starship`   | `~/.config/starship.toml`        |
| `zsh`        | `~/.zshrc`, `~/.zshenv`          |

## Adding a new dotfile

Keep each app's files directly in its package directory. For example, store
`~/.config/foo/config.toml` as `foo/config.toml`, then add this entry to
`mise/mise.toml`:

```toml
[dotfiles]
"~/.config/foo/config.toml" = { source = "~/dotfiles/foo/config.toml", mode = "symlink" }
```

The key declares the target location, and the source declares the checkout file
that it links to. Apply the link with `mise dot apply`.

Check what is linked, or diff pending changes:

```bash
mise dot status
mise dot diff
```

A real file where a link belongs is a conflict — move it aside or pass `--force`.
`archive/` is retired config and is not linked.

### Applying changes

To apply edits you made locally in `~/dotfiles`:

```bash
mise bootstrap
```

That is the whole command. `~/.config/mise.toml` is a symlink into the checkout,
so your edits are already live; bootstrap re-reads the config and brings the
machine in line with it — new links applied, new packages poured, new tools
installed. It is idempotent, so running it on an unchanged config does nothing.

Preview first with `mise bootstrap --dry-run`, or scope it to one phase:
`mise dot apply` for links only, `mise install` for tools only.

Inspect state and scope a run:

```bash
mise bootstrap --dry-run                    # preview every phase
mise bootstrap plan                         # changes declarative resources would make
mise bootstrap status --missing             # what is not in place yet
mise bootstrap --only tools                 # run one phase (see phase names in --help)
mise bootstrap --skip tools,task            # run everything except these phases
mise bootstrap packages status              # managed formulae and casks
mise bootstrap macos defaults status        # macOS preferences
mise bootstrap user apply --dry-run         # login shell
```

`--only` and `--skip` cannot be combined.

Once `origin` uses an SSH host alias rather than `github.com` (step 4), use `mise
bootstrap` — not `--from`, which requires the origin to match the requested URL.

## Updating tools and packages

`[tools]` and `[bootstrap.packages]` update through separate commands: mise owns
tool versions and pins them in `mise.lock`, while Homebrew formulae and casks
are re-poured from their current bottles.

```bash
mise upgrade                                        # install them and update mise.lock OR use the following commands.
mise lock --bump && mise install --locked           # This is a more CI friendly approach for updating lockfile. refresh mise.lock, then commit it
mise bootstrap packages upgrade --manager brew      # formulae
mise bootstrap packages upgrade --manager brew-cask # casks
```

`mise upgrade` is a simpler alternative for tools. It installs newer versions
within the ranges in `mise.toml` and updates `mise.lock` in the same step:

To adopt a newer version deliberately, bump it in `mise/mise.toml`
(`mise use <tool>@<version>` does this for you) and commit the refreshed
`mise.lock` alongside it.

Removing a declaration stops mise managing a package but does not uninstall it.
Clean those up with:

```bash
mise bootstrap packages prune --manager brew --dry-run
```

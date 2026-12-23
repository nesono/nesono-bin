# README

## Removing obsolete integrations

Run `bash cleanup_obsolete_integrations.sh` to preview cleanup, then run it with
`--apply` to apply it. Run it from the checkout used for the original installation.
It archives repository-owned configuration links and tmux plugins under
`~/.local/state/nesono-bin/`, backs up Fish configuration before removing nesono-bin
entries, and clears Fish universal path entries when Fish is available. Regular
configuration files and unrelated links are preserved. Applications are not
uninstalled. Restart any open Fish sessions after cleanup; if Fish is unavailable,
its universal variables are left untouched until cleanup is rerun with Fish installed.
Cleanup also archives repository-owned `~/.tigrc`, `~/.vimrc`, and `~/.vim` links.
Neovim remains supported; the plain Vim configuration and Windows installer have
been removed.

## Description

Useful helper scripts and personal doffiles for all purposes. See the documentation and comments in
each file for usage.

## Installation

For the NixOS laptop's personal desktop and shell configuration, see the
[Home Manager guide](home-manager/README.md). It documents capturing DMS/Ghostty
preferences and activating the `ji` configuration independently of NixOS.

The repository could be (but is not restricted to be) cloned into the home directory of the user, e.g. by
```
cd ~/
git clone git://github.com/nesono/nesono-bin.git
```

For installation (sourcing in original dotfiles, etc.)
simply invoke
```
~/nesono-bin/install_nesono-bin
```

The installation script might be invoked several times without
harming your settings.

For a nice git setup (git needs to be installed already), invoke
```
git_setup.sh
```

## Move or rename a file in Neovim

Press `<Space>bm` to edit the current file's path in Snacks. The path starts
at the Obsidian vault, Git root, working directory, or file's parent, in
that order. You can also type an absolute path, `~/`, or `../`.

The list shows the contents of the directory in the input. Press Esc to
enter normal mode, then use j and k to select a folder. Tab inserts it before
the filename. Press i to resume editing, Enter to accept the path, or Esc in
normal mode to cancel. Neovim asks before creating missing directories.

The picker asks before saving unsaved changes and refuses to overwrite an
existing destination. It saves the new file before removing the original. Attached
language servers can update references, including Obsidian backlinks. Review
and save any changed buffers.

## Obsidian vault location

Neovim uses the maintained `obsidian-nvim/obsidian.nvim` fork with Snacks as its
picker; fzf-lua is not required. This plugin requires Neovim 0.11 or newer and
`ripgrep` for search. Use commands such as `:Obsidian quick_switch` and
`:Obsidian search`.

When the vault directory exists, these Neovim shortcuts work in normal mode
even before you open a Markdown file.

| Shortcut | Action |
| --- | --- |
| `<Space>ov` | Open the vault in Oil |
| `<Space>oq` | Switch notes by name |
| `<Space>os` | Search note contents |
| `<Space>on` | Create a note |

Neovim folds YAML front matter at the top of vault notes into a single
metadata line. With the cursor on that line, use `za` to toggle the fold,
`zo` to open it, or `zc` to close it.

Neovim uses `~/Documents/obsidian/` as the default Obsidian vault. To use a
different directory on a machine, set `OBSIDIAN_VAULT` in that machine's local
shell configuration (for example, `~/.zshrc`):

```sh
export OBSIDIAN_VAULT="$HOME/Documents/my-vault"
```

Restart your shell and launch Neovim from it so Neovim inherits the variable.
Keep this setting local to each machine; no repository changes are needed when
vault locations differ. GUI launchers must also supply this environment variable
if you launch Neovim outside a terminal.

## Local usage report

After restarting Zsh and Neovim, repo command and custom mapping usage is recorded
locally. Run:

```sh
nesono-usage                    # counts and last use over the past 30 days
nesono-usage --since 7d
nesono-usage --all --category nvim
nesono-usage --category shell
```

If the checkout is not on your PATH, run `./nesono-usage` from the checkout.
The report requires Python 3.9 or later; recording requires no Python process.

Events contain only a Unix timestamp, `shell` or `nvim`, and an action label.
They are appended to `${XDG_STATE_HOME:-$HOME/.local/state}/nesono-bin/usage.tsv`
with owner-only permissions for newly created files. No data is sent anywhere.
Export `NESONO_USAGE=0` before starting Zsh/Neovim to disable recording. Delete
`usage.tsv` to reset the history. Recording errors are silently ignored.

Coverage:

- Zsh records the first command submitted at the prompt when it is a repo script,
  helper function, or recognized repo alias. This includes explicit script paths.
  It counts invocations, including failed commands, rather than successful work.
  Commands inside scripts, later commands in pipelines/compound commands,
  interpreter-prefixed calls (`bash script.sh`), and calls via `sudo` are not counted.
- Neovim records the custom mappings declared in this repo, including lazy plugin
  key specs for Snacks, Trouble, WhichKey, and Undotree. Rows use mapping descriptions
  (or key sequences when there is no description). Mappings with the same label
  share a count, including global and Fugitive-local commit shortcuts. Opening a
  prompt counts even if you cancel it. Built-in plugin mappings, automatic plugin
  behavior, and commands typed directly on the command line are not counted.
- No history is imported. An absent row means no observed usage within this coverage,
  rather than proof that a script or plugin is unused.

New Neovim mappings can use `require("config.usage").map` with the same arguments
as `vim.keymap.set`; lazy specs can use `require("config.usage").plugin(spec)`.
For other explicit actions, call `require("config.usage").record("static label")`.
Keep labels static so paths and content never enter the log.

Run telemetry checks with `python3 -m unittest discover -s tests -v`.

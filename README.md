# dotfiles

Personal dotfiles for **CachyOS + Niri + Noctalia**, managed with
[chezmoi](https://www.chezmoi.io/) and [Ansible](https://github.com/ansible/ansible).
Syncs configs across two laptops with a one-command bootstrap.

## Machines

| Machine | Hostname | Login manager |
|---|---|---|
| Framework 13 | `fw13` | Noctalia greeter (greetd) |
| Dell XPS 15 9500 | `xps15` | SDDM |

Everything is shared except the login manager, selected automatically by hostname.

## What lives where

- **chezmoi** (`home/`) — user dotfiles in `~`: Niri, Noctalia, kitty, yazi,
  fish, nvim (LazyVim), starship, plus settings-only for vesktop & Code - OSS.
- **Ansible** (`ansible/`) — packages (pacman + AUR via `paru`) and the greeter
  service per machine.

AUR helper: **paru**.

## Bootstrap a new machine

```sh
sh -c "$(curl -fsLS https://get.chezmoi.io)" -- init --apply https://github.com/toshdini/dotfile.git
```

This installs chezmoi, applies dotfiles, then runs the Ansible playbook to
install packages and enable the correct greeter.

## Daily use

```sh
chezmoi add ~/.config/<app>/<file>   # track a new file
chezmoi diff                         # preview changes
chezmoi update -v                    # pull + apply latest on any machine
```

See [docs/DESIGN.md](docs/DESIGN.md) for the full design.

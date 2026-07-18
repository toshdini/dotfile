# dotfiles

Personal dotfiles for **CachyOS + Niri + Noctalia**, managed with
[chezmoi](https://www.chezmoi.io/) and [Ansible](https://github.com/ansible/ansible).
Syncs configs across two laptops with a one-command bootstrap.

## Machines

| Machine | Hostname | Login manager |
|---|---|---|
| Framework 13 | `fw13` | Noctalia greeter (greetd) |
| Dell XPS 15 9500 | `xps15` | Noctalia greeter (greetd) |

Both machines use greetd + the Noctalia greeter; SDDM is masked.

## What lives where

- **chezmoi** (`home/`) — user dotfiles in `~`: Niri, Noctalia, kitty, yazi,
  fish, nvim (LazyVim), starship, plus settings-only for vesktop & Code - OSS.
- **Ansible** (`ansible/`) — packages (pacman + AUR via `paru`) and the greetd +
  Noctalia greeter setup.

AUR helper: **paru**.

## Bootstrap a new machine

```sh
sh -c "$(curl -fsLS https://get.chezmoi.io)" -- init --apply toshdini
```

This installs chezmoi, applies dotfiles, then runs the Ansible playbook to
install packages and enable the correct greeter.

## Per-machine setup

The machine identity (and therefore the login manager) is derived from the
**hostname**, so set it first on a fresh install:

```sh
# Framework 13
sudo hostnamectl set-hostname fw13

# Dell XPS 15 9500
sudo hostnamectl set-hostname xps15
```

Then bootstrap:

```sh
sh -c "$(curl -fsLS https://get.chezmoi.io)" -- init --apply toshdini
chezmoi apply -v      # runs the Ansible playbook (asks for sudo password)
```

> The bootstrap clones the repo to `~/.local/share/chezmoi`. If you keep the
> working copy elsewhere (e.g. `~/Projects/dotfiles`), point chezmoi at it with
> `sourceDir` in `~/.config/chezmoi/chezmoi.toml` — this is machine-local and
> not committed.

## Daily use

```sh
chezmoi add ~/.config/<app>/<file>   # track a new file
chezmoi diff                         # preview changes
chezmoi update -v                    # pull + apply latest on any machine
```

See [docs/DESIGN.md](docs/DESIGN.md) for the full design.

# Dotfiles — Initial Design

Managing dotfiles + system provisioning across two CachyOS laptops using
**chezmoi** (dotfiles) + **Ansible** (packages & system state).

> Status: **Design phase.** Apps to install and configs to track will be added
> in the next iteration. This document captures the architecture and decisions
> so implementation is mechanical from here.

---

## 1. Goals

- One git repo, single source of truth, syncing config between both laptops.
- Bring up a **fresh CachyOS install to a fully configured desktop with one command**.
- Handle the *small* per-machine differences cleanly (greeter/login manager).
- Keep secrets out of the repo.
- `chezmoi update` on either machine pulls + applies the latest state.

---

## 2. Machine Inventory

| | **Framework 13** | **Dell XPS 15 9500** |
|---|---|---|
| Base OS | CachyOS (Arch-based) | CachyOS (Arch-based) |
| Compositor | Niri | Niri |
| Desktop shell | Noctalia | Noctalia |
| Login / greeter | **Noctalia greeter** (greetd) | **SDDM** (default) |
| chezmoi machine id | `fw13` | `xps15` |

**Everything is shared except the login manager.** That is the single axis of
divergence the templating strategy has to handle.

### Hostnames (resolved)
Each machine now has a **unique hostname**, so `.chezmoi.hostname` is the
machine identity — no prompt needed:

| Machine | Hostname |
|---|---|
| Framework 13 | `fw13` (✅ set) |
| Dell XPS 15 | `xps15` (to set: `sudo hostnamectl set-hostname xps15`) |

The `.machine` / `.greeter` data variables are derived directly from
`.chezmoi.hostname` in `.chezmoi.toml.tmpl`.

---

## 3. Tool Responsibilities (division of labor)

Keep a hard boundary so the two tools never fight:

| Concern | Owner |
|---|---|
| Packages (pacman / AUR) | **Ansible** |
| System services (enable greetd/sddm, etc.) | **Ansible** |
| System-level files under `/etc` | **Ansible** (needs root) |
| User dotfiles under `~` (Niri, Noctalia, shell, etc.) | **chezmoi** |
| Per-machine file differences / secrets | **chezmoi** (templates + age) |

**Rule of thumb:** if it needs `root`, it's Ansible; if it lives in `$HOME`,
it's chezmoi.

---

## 4. How the two tools connect

chezmoi drives the whole run. Ansible is invoked *from* chezmoi via a run
script, so `chezmoi apply` is the single entry point.

```
chezmoi init --apply <repo>
        │
        ├─ writes dotfiles into ~  (Niri, Noctalia, shell, …)
        │
        └─ run_onchange_ script  ──►  ansible-playbook (local connection)
                                          ├─ installs packages
                                          ├─ enables services
                                          └─ writes /etc files (become: true)
```

- The bootstrap script installs Ansible first (if missing) so a truly empty
  machine works.
- The playbook runs against `localhost` with `connection: local`.
- `run_onchange_` re-runs only when the playbook/package list changes, so
  repeated `chezmoi apply` stays fast.

---

## 5. Proposed repo layout

chezmoi source dir lives **inside** this repo under `home/` (selected via a
`.chezmoiroot` file), so chezmoi and Ansible share one git repo without
colliding. Naming uses chezmoi's [source-state attributes](https://www.chezmoi.io/reference/source-state-attributes/)
(`dot_` → `.`, `private_`, `symlink_`, `.tmpl`, etc.).

```
dotfiles/                      # git repo root (pushed to GitHub)
├── .chezmoiroot                # contains "home" → chezmoi manages home/ only
│
├── home/                       # = chezmoi source dir
│   ├── .chezmoiignore          # runtime state / secrets never synced
│   └── dot_config/             # → ~/.config
│       ├── niri/  kitty/  yazi/  nvim/  noctalia/
│       ├── fish/config.fish
│       ├── starship.toml
│       ├── private_vesktop/        # settings only (no session tokens)
│       └── private_Code - OSS/     # User/settings.json + snippets only
│
├── run_onchange_10-provision.sh.tmpl   # bootstraps + runs ansible
│
├── ansible/
│   ├── ansible.cfg            # local inventory + yaml output
│   ├── inventory.ini          # localhost, connection=local
│   ├── playbook.yml           # top-level play (packages, greeter service)
│   └── roles/
│       ├── base/              # installs mirrored package manifests
│       │   ├── files/
│       │   │   ├── pkglist-repo.txt   # `pacman -Qqen` snapshot (207 pkgs)
│       │   │   └── pkglist-aur.txt    # `pacman -Qqem` snapshot (3 pkgs)
│       │   └── tasks/main.yml
│       ├── greeter-noctalia/  # fw13: enable greetd, disable sddm
│       └── greeter-sddm/      # xps15: enable sddm, disable greetd
│
└── docs/
    └── DESIGN.md              # this file
```

---

## 6. Per-machine differences

### 6.1 chezmoi config template — `.chezmoi.toml.tmpl`
Runs at `chezmoi init`, derives the machine identity from the hostname, and
exposes `.machine` + `.greeter` to every template. No prompt required.

```toml
{{- $machine := .chezmoi.hostname -}}
{{- $greeter := "sddm" -}}
{{- if eq $machine "fw13" }}{{ $greeter = "noctalia" }}{{ end -}}
[data]
    machine = {{ $machine | quote }}
    greeter = {{ $greeter | quote }}
```

### 6.2 Ansible picks the greeter role
```yaml
# playbook.yml (excerpt)
roles:
  - base
  - niri
  - noctalia
  - role: greeter-noctalia
    when: machine == "fw13"
  - role: greeter-sddm
    when: machine == "xps15"
```
`machine` is passed from chezmoi into the playbook via `--extra-vars`.

### 6.3 File-level differences
For a config file that differs only slightly per machine, use one `.tmpl`:
```
{{ if eq .greeter "sddm" }}...{{ else }}...{{ end }}
```
For files that exist on only one machine, list them in `.chezmoiignore`:
```
{{ if ne .machine "fw13" }}.config/greetd{{ end }}
```

---

## 7. Bootstrap flow (fresh machine, one command)

```sh
sh -c "$(curl -fsLS https://get.chezmoi.io)" -- init --apply <github-user>
```

Sequence:
1. Install chezmoi.
2. `chezmoi init` clones the repo, runs `.chezmoi.toml.tmpl` → derives the
   machine id from the hostname.
3. chezmoi writes all dotfiles into `~`.
4. `run_onchange_10-provision.sh.tmpl` fires:
   - ensures `ansible` is installed (`pacman -S --needed ansible`),
   - runs `ansible-playbook ansible/playbook.yml -e "machine=<id>" --ask-become-pass`.
5. Ansible installs packages, enables the correct greeter, writes `/etc`.
6. Reboot → configured desktop.

---

## 8. Day-to-day workflow

| Action | Command |
|---|---|
| Track a new file | `chezmoi add ~/.config/<app>/<file>` |
| Edit tracked file | `chezmoi edit ~/.config/<app>/<file>` |
| Preview changes | `chezmoi diff` |
| Apply locally | `chezmoi apply -v` |
| Commit + push | `chezmoi cd` → `git add . && git commit && git push` |
| Pull + apply on other machine | `chezmoi update -v` |

Optional: enable chezmoi [auto-commit/push](https://www.chezmoi.io/user-guide/daily-operations/#automatically-commit-and-push-changes)
so edits sync without manual git.

---

## 9. Secrets

Repo is planned as **public-safe by default**. Anything sensitive
(SSH keys, tokens, Wi-Fi, etc.):

- Encrypt with **age** (`chezmoi` native): `chezmoi add --encrypt <file>` →
  stored as `encrypted_*.age`, decrypted only on apply.
- Never commit plaintext secrets; keep the age identity key off the repo.

Decision needed later: public or private GitHub repo. Private repo simplifies
things but age-encryption is still recommended for the truly sensitive bits.

---

## 10. Open questions / next inputs needed from you

1. **~~App list~~** — ✅ mirrored from fw13: `pacman -Qqen` (207 repo) +
   `pacman -Qqem` (3 AUR: `noctalia-git`, `noctalia-greeter`, `swift-bin`)
   snapshotted into `ansible/roles/base/files/`. Refresh anytime by re-running
   those two commands into the same files.
2. **~~Config list~~** — ✅ tracked from fw13: `niri`, `kitty`, `yazi`, `nvim`
   (LazyVim), `fish` (config.fish), `noctalia`, `starship.toml`, plus
   settings-only for `vesktop` and `Code - OSS`. Not tracked: `zen` (browser
   profile — use Zen sync), `tmux` (no config exists yet).
3. **~~Hostname strategy~~** — ✅ resolved: unique hostnames (`fw13` set,
   `xps15` pending). Templating uses `.chezmoi.hostname`, no prompt.
4. **Repo visibility** — public or private GitHub repo?
5. **AUR helper** — `paru` / `yay`? (CachyOS ships `paru` by default.)

Provide (1) and (2) and I'll populate the roles, templates, and `.chezmoiignore`.

---

## 11. References

- chezmoi — https://www.chezmoi.io/
- chezmoi command overview — https://www.chezmoi.io/user-guide/command-overview/
- Ansible — https://github.com/ansible/ansible
- Video reference — https://www.youtube.com/watch?v=L_Y3s0PS_Cg

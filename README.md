# dotfiles

Personal dotfiles managed with the **bare git repo** method — your home
directory is the git work tree, so there are no symlinks and no extra tools.

## What's here
- `.ssh/config.d/homelab.conf` — SSH host for the homelab node (`ssh homelab`)
- `.zshrc` — zsh / oh-my-zsh config
- `.gitignore` — blocks private keys & secrets from ever being committed

Private keys are **never** stored here — they live in a password manager.

## Apply to a machine (Linux: new or existing)

**1. Clone the repo as a bare repo and set up the `dotfiles` alias:**
```bash
git clone --bare https://github.com/willuhmjs/dotfiles.git $HOME/.dotfiles
alias dotfiles='git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME'
```

**2. Check the files out into your home directory:**
```bash
dotfiles checkout
```
- On a **new** machine this just works.
- On an **existing** machine, if you already have e.g. a `~/.zshrc`, checkout
  will refuse and list the conflicting files (git won't clobber them). Back them
  up and retry:
  ```bash
  mkdir -p ~/.dotfiles-backup
  dotfiles checkout 2>&1 | grep -E '^\s+\.' | awk '{print $1}' | \
    xargs -I{} sh -c 'mkdir -p ~/.dotfiles-backup/$(dirname {}); mv ~/{} ~/.dotfiles-backup/{}'
  dotfiles checkout
  ```
  Your originals are safe in `~/.dotfiles-backup/`.

**3. Hide untracked files so `dotfiles status` only shows managed ones:**
```bash
dotfiles config --local status.showUntrackedFiles no
```

**4. Make SSH load `config.d` (needed once per machine, if not already):**
```bash
grep -qxF 'Include ~/.ssh/config.d/*.conf' ~/.ssh/config 2>/dev/null || { \
  mkdir -p ~/.ssh && chmod 700 ~/.ssh; \
  printf 'Include ~/.ssh/config.d/*.conf\n\n%s' "$(cat ~/.ssh/config 2>/dev/null)" > ~/.ssh/config.tmp; \
  mv ~/.ssh/config.tmp ~/.ssh/config; chmod 600 ~/.ssh/config; }
```

**5. Add your private key** (`~/.ssh/homelab`) from your password manager:
```bash
# paste the key into the file, then:
chmod 600 ~/.ssh/homelab
ssh homelab        # should log in with no password
```

> The `dotfiles` alias is also defined in `.zshrc`, so after step 2 new shells
> have it automatically. macOS is the same flow (swap package manager as needed).

## Day-to-day
```bash
dotfiles status
dotfiles add ~/.somefile
dotfiles commit -m "..."
dotfiles push
```

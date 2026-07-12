# dotfiles

Personal dotfiles managed with the **bare git repo** method (home directory is
the work tree — no symlinks, no extra tools).

## What's here
- `.ssh/config.d/homelab.conf` — SSH host for the homelab node (`ssh homelab`)
- `.zshrc` — zsh / oh-my-zsh config
- `.gitignore` — blocks private keys & secrets from ever being committed

Private keys are **never** stored here — they live in a password manager.

## Use on a new machine
```bash
git clone --bare git@github.com:willuhmjs/dotfiles.git $HOME/.dotfiles
alias dotfiles='git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME'
dotfiles checkout          # if it errors, back up the listed files, then re-run
dotfiles config --local status.showUntrackedFiles no

# make ssh pick up config.d (once, if not already present):
grep -qxF 'Include ~/.ssh/config.d/*.conf' ~/.ssh/config 2>/dev/null || \
  printf 'Include ~/.ssh/config.d/*.conf\n\n%s' "$(cat ~/.ssh/config 2>/dev/null)" > ~/.ssh/config.tmp && mv ~/.ssh/config.tmp ~/.ssh/config
```
Then drop your `~/.ssh/homelab` private key in from your password manager and
`ssh homelab` works.

## Day-to-day
```bash
dotfiles status
dotfiles add ~/.somefile
dotfiles commit -m "..."
dotfiles push
```

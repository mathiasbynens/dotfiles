# Mathias’s dotfiles

> **Usage dans cette workstation :** ce dépôt est un checkout Git directement dans `$HOME`, pas une opération de copie depuis un clone séparé. Avant toute synchronisation, préserver les modifications locales de `.bashrc`. Voir [contrat Option A](docs/workstation-ownership.md) et [roadmap workstation](docs/roadmap-workstation.md).


![Screenshot of my shell prompt](https://i.imgur.com/EkEtphC.png)

## Installation

**Warning:** If you want to give these dotfiles a try, you should first fork this repository, review the code, and remove things you don’t want or need. Don’t blindly use my settings unless you know what that entails. Use at your own risk!

### Nabla : contrôle sûr, sans installation implicite

Ce fork utilise Git directement dans le HOME sur Ubuntu ; l'ancien
`bootstrap.sh` (copie par `rsync`) est désormais **désactivé** pour éviter
d'écraser les configurations et secrets du poste. Ne pas utiliser les
anciennes commandes `source bootstrap.sh`, `--force` ou un installateur
`curl | sh` venant du dépôt upstream.

```bash
bash bootstrap.sh --check
python3 -B scripts/test-home-policy.py
```

Il s'agit d'une **recette hors ligne**, pas d'une installation. Pour préparer
une réinstallation Ubuntu / Mac et évaluer Chezmoi ou GNU Stow, consulter
[bootstrap-home-offline](docs/bootstrap-home-offline.md) et
[workstation-ownership](docs/workstation-ownership.md). Aucun script de ce
dépôt ne doit déployer des secrets dans un environnement professionnel.

### Specify the `$PATH`

If `~/.path` exists, it will be sourced along with the other files, before any feature testing (such as [detecting which version of `ls` is being used](https://github.com/mathiasbynens/dotfiles/blob/aff769fd75225d8f2e481185a71d5e05b76002dc/.aliases#L21-L26)) takes place.

Here’s an example `~/.path` file that adds `/usr/local/bin` to the `$PATH`:

```bash
export PATH="/usr/local/bin:$PATH"
```

### Add custom commands without creating a new fork

If `~/.extra` exists, it will be sourced along with the other files. You can use this to add a few custom commands without the need to fork this entire repository, or to add commands you don’t want to commit to a public repository.

My `~/.extra` looks something like this:

```bash
# Git credentials
# Not in the repository, to prevent people from accidentally committing under my name
GIT_AUTHOR_NAME="Mathias Bynens"
GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME"
git config --global user.name "$GIT_AUTHOR_NAME"
GIT_AUTHOR_EMAIL="mathias@mailinator.com"
GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"
git config --global user.email "$GIT_AUTHOR_EMAIL"
```

You could also use `~/.extra` to override settings, functions and aliases from my dotfiles repository. It’s probably better to [fork this repository](https://github.com/mathiasbynens/dotfiles/fork) instead, though.

### Sensible macOS defaults

When setting up a new Mac, you may want to set some sensible macOS defaults:

```bash
./.macos
```

### Install Homebrew formulae

When setting up a new Mac, you may want to install some common [Homebrew](https://brew.sh/) formulae (after installing Homebrew, of course):

```bash
./brew.sh
```

Some of the functionality of these dotfiles depends on formulae installed by `brew.sh`. If you don’t plan to run `brew.sh`, you should look carefully through the script and manually install any particularly important ones. A good example is Bash/Git completion: the dotfiles use a special version from Homebrew.

### Schedule Homebrew auto-update

To keep Homebrew up to date automatically, use [`domt4/autoupdate`](https://github.com/DomT4/homebrew-autoupdate):

```bash
brew tap domt4/autoupdate
brew trust --command domt4/autoupdate/autoupdate
brew autoupdate start 09:00 --upgrade
```

This schedules Homebrew to run every day at 09:00. It will update Homebrew’s package metadata and upgrade installed formulae and casks.

To check the current configuration:

```bash
brew autoupdate status
```

To view the logs:

```bash
brew autoupdate logs
```

To stop and remove the schedule:

```bash
brew autoupdate delete
```

## Feedback

Suggestions/improvements
[welcome](https://github.com/mathiasbynens/dotfiles/issues)!

## Author

| [![twitter/mathias](http://gravatar.com/avatar/24e08a9ea84deb17ae121074d0f17125?s=70)](http://twitter.com/mathias "Follow @mathias on Twitter") |
| --- |
| [Mathias Bynens](https://mathiasbynens.be/) |

## Thanks to…

* @ptb and [his _macOS Setup_ repository](https://github.com/ptb/mac-setup)
* [Ben Alman](http://benalman.com/) and his [dotfiles repository](https://github.com/cowboy/dotfiles)
* [Cătălin Mariș](https://github.com/alrra) and his [dotfiles repository](https://github.com/alrra/dotfiles)
* [Gianni Chiappetta](https://butt.zone/) for sharing his [amazing collection of dotfiles](https://github.com/gf3/dotfiles)
* [Jan Moesen](http://jan.moesen.nu/) and his [ancient `.bash_profile`](https://gist.github.com/1156154) + [shiny _tilde_ repository](https://github.com/janmoesen/tilde)
* Lauri ‘Lri’ Ranta for sharing [loads of hidden preferences](https://web.archive.org/web/20161104144204/http://osxnotes.net/defaults.html)
* [Matijs Brinkhuis](https://matijs.brinkhu.is/) and his [dotfiles repository](https://github.com/matijs/dotfiles)
* [Nicolas Gallagher](http://nicolasgallagher.com/) and his [dotfiles repository](https://github.com/necolas/dotfiles)
* [Sindre Sorhus](https://sindresorhus.com/)
* [Tom Ryder](https://sanctum.geek.nz/) and his [dotfiles repository](https://sanctum.geek.nz/cgit/dotfiles.git/about)
* [Kevin Suttle](http://kevinsuttle.com/) and his [dotfiles repository](https://github.com/kevinSuttle/dotfiles) and [macOS-Defaults project](https://github.com/kevinSuttle/macOS-Defaults), which aims to provide better documentation for [`~/.macos`](https://mths.be/macos)
* [Haralan Dobrev](https://hkdobrev.com/)
* Anyone who [contributed a patch](https://github.com/mathiasbynens/dotfiles/contributors) or [made a helpful suggestion](https://github.com/mathiasbynens/dotfiles/issues)

## Contribution et CI

Les PR Draft et Ready conservent le contrôle Pre-commit. Ne pas utiliser de directive globale de skip CI dans les commits de travail ou de synchronisation. Voir [politique des agents](docs/agent-global-modes.md#ci-de-publication--contrôles-non-contournables).

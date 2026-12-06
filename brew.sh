#!/usr/bin/env bash

# Install command-line tools using Homebrew.

# Make sure we’re using the latest Homebrew.
brew update

# Upgrade any already-installed formulae.
brew upgrade

# Save Homebrew’s installed location.
BREW_PREFIX=$(brew --prefix)

###############################################################################
# Everyday tools                                                              #
###############################################################################

brew install git
brew install git-lfs
brew install wget
brew install jq
brew install ripgrep
brew install mise
brew install htop
brew install btop
brew install nano  # macOS `nano` is really `pico`
brew install rsync # newer than the one macOS ships
brew install tmux
brew install bat
brew install fd
brew install eza
brew install zoxide
brew install tree
brew install tlrc # provides the `tldr` command
brew install fzf
brew install fnm
brew install pnpm

# Already part of macOS: curl, unzip, tar, sqlite3, lsof, tcpdump.
# `strace` is Linux only. On macOS, try `sudo fs_usage` or `sample`.

###############################################################################
# Shell                                                                       #
###############################################################################

brew install zsh
brew install starship
brew install thefuck

# oh-my-zsh has no Homebrew formula, so use its installer.
# `KEEP_ZSHRC` stops it from replacing `~/.zshrc`.
if [ ! -d "$HOME/.oh-my-zsh" ]; then
	RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi

###############################################################################
# Other utilities                                                             #
###############################################################################

# Install GNU core utilities (those that come with macOS are outdated).
# Don’t forget to add `$(brew --prefix coreutils)/libexec/gnubin` to `$PATH`.
brew install coreutils
ln -s "${BREW_PREFIX}/bin/gsha256sum" "${BREW_PREFIX}/bin/sha256sum"

# Install some other useful utilities like `sponge`.
brew install moreutils
# Install GNU `find`, `locate`, `updatedb`, and `xargs`, `g`-prefixed.
brew install findutils
# Install GNU `sed`, overwriting the built-in `sed`.
brew install gnu-sed
# Install a modern version of Bash.
#brew install bash
#brew install bash-completion@2

# Install GnuPG to enable PGP-signing commits.
brew install gnupg

# Install more recent versions of some macOS tools.
brew install vim
brew install grep
brew install openssh
brew install screen
brew install gmp

brew install ack
#brew install exiv2
brew install lua
brew install lynx
brew install p7zip
brew install pigz
brew install pv
brew install rename
brew install rlwrap
brew install ssh-copy-id
brew install vbindiff
brew install zopfli

###############################################################################
# Not needed any more                                                         #
###############################################################################

# PHP and web fonts
# brew install php
# brew install woff2

# Security / CTF tools; see https://github.com/ctfs/write-ups.
# brew install aircrack-ng
# brew install bfg
# brew install binutils
# brew install binwalk
# brew install cifer
# brew install dex2jar
# brew install dns2tcp
# brew install fcrackzip
# brew install foremost
# brew install hydra
# brew install john
# brew install knock
# brew install netpbm
# brew install nmap
# brew install pngcheck
# brew install socat
# brew install sqlmap
# brew install tcpflow
# brew install tcpreplay
# brew install ucspi-tcp # `tcpserver` etc.
# brew install xpdf
# brew install xz

# Kubernetes
# brew install kubernetes-cli
# brew install kubectx
# brew install k9s

# Media and images
# brew install gs
# brew install imagemagick
# brew install handbrake # video editing
# brew install gtk4 adwaita-icon-theme ffmpeg librsvg libheif libraw # https://github.com/qarmin/czkawka/blob/master/czkawka_gui/README.md

###############################################################################
# Apps                                                                        #
###############################################################################

brew install --cask raycast
# brew install --cask figma
brew install --cask caffeine
brew install --cask bruno
# no usage anymore brew install --cask kap
brew install --cask bitwarden
brew install --cask karabiner-elements
brew install --cask rectangle
# no usage anymore brew install --cask kit
# no usage anymore brew install --cask spline
brew install --cask obsidian
brew install --cask discord
brew install --cask ghostty
# no usage anymore brew install --cask iterm2
brew install --cask notion
brew install --cask stats
# no usage anymore brew install --cask jordanbaird-ice
brew trust --formula devvmhq/tap/devvm
brew install devvmhq/tap/devvm

# Remove outdated versions from the cellar.
brew cleanup

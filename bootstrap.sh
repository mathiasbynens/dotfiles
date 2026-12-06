#!/usr/bin/env bash

# This script is sourced, so it has to work in both Bash and zsh.
# zsh does not set `BASH_SOURCE`, but `$0` holds the script path when sourcing.
cd "$(dirname "${BASH_SOURCE:-$0}")";

git pull origin main;

function doIt() {
	rsync --exclude ".git/" \
		--exclude ".DS_Store" \
		--exclude ".osx" \
		--exclude "bootstrap.sh" \
		--exclude "README.md" \
		--exclude "MACOS.md" \
		--exclude "LICENSE-MIT.txt" \
		-avh --no-perms . ~;
	if [ -n "$ZSH_VERSION" ]; then
     source ~/.zshrc;
  	elif [ -n "$BASH_VERSION" ]; then
     source ~/.bash_profile;
  	else
     echo 'unknown shell'
  	fi
}

if [ "$1" = "--force" ] || [ "$1" = "-f" ]; then
	doIt;
else
	printf "This may overwrite existing files in your home directory. Are you sure? (y/n) ";
	read -r REPLY;
	if [[ $REPLY =~ ^[Yy]$ ]]; then
		doIt;
	fi;
fi;
unset doIt;

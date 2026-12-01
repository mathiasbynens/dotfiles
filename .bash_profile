# Add `~/bin` to the `$PATH`
export PATH="$HOME/bin:$PATH";

# Load the shell dotfiles, and then some:
# * ~/.path can be used to extend `$PATH`.
# * ~/.exports contains common environment variables
# * ~/.aliases contains common aliases
# * ~/.functions.d/ contains modular shell functions
# * ~/.extra can be used for other settings you don't want to commit.
for file in ~/.{path,bash_prompt,exports,aliases,extra,osx}; do
	[ -r "$file" ] && [ -f "$file" ] && source "$file";
done;
unset file;

# Load modular functions from ~/.functions.d/
for func_file in ~/.functions.d/*.sh; do
	[ -r "$func_file" ] && [ -f "$func_file" ] && source "$func_file";
done;
unset func_file;

# Load secrets file (environment variables, credentials)
[ -r "$HOME/.bash_secrets" ] && [ -f "$HOME/.bash_secrets" ] && source "$HOME/.bash_secrets";

# Per-host opt-outs: profiles listed here are not loaded on that machine.
# Match on the short hostname (zsh $HOST / bash $HOSTNAME); space-separated names.
case "${HOST:-$HOSTNAME}" in
  abuxton-Home-Macbook-Pro*) _skip_profiles=" bob " ;;  # primary Mac: no IBM Bob
  *) _skip_profiles=" " ;;
esac
_skip_profile() { local n="${1##*/.}"; n="${n%_profile}"; [[ "$_skip_profiles" == *" $n "* ]]; }

# Load context-specific profile files (bash-compatible only)
# Note: Some profiles are zsh-specific (.uv_profile, etc.) and are skipped
# Shell-compatible profiles (these work in both bash and zsh):
for profile in ~/.{brew,ruby,go,rust,aws,azure,gcloud,docker,kubernetes,vault,terraform,bob,openai,claude,instruqt,vscode,atlasssian,hashicorp,rancher,vagrant,github}_profile; do
  _skip_profile "$profile" && continue
  [ -r "$profile" ] && [ -f "$profile" ] && source "$profile" 2>/dev/null;
done
unset profile _skip_profiles
unset -f _skip_profile

# Source python profile if available and bash-compatible
[ -r "$HOME/.python_profile" ] && [ -f "$HOME/.python_profile" ] && \
  grep -q "autoload\|compdef\|typeset -" "$HOME/.python_profile" || source "$HOME/.python_profile"

# Case-insensitive globbing (used in pathname expansion)
shopt -s nocaseglob;

# Append to the Bash history file, rather than overwriting it
shopt -s histappend;

# Autocorrect typos in path names when using `cd`
shopt -s cdspell;

# Enable some Bash 4 features when possible:
# * `autocd`, e.g. `**/qux` will enter `./foo/bar/baz/qux`
# * Recursive globbing, e.g. `echo **/*.txt`
for option in autocd globstar; do
	shopt -s "$option" 2> /dev/null;
done;

# Add tab completion for many Bash commands
if which brew &> /dev/null && [ -r "$(brew --prefix)/etc/profile.d/bash_completion.sh" ]; then
	# Ensure existing Homebrew v1 completions continue to work
	export BASH_COMPLETION_COMPAT_DIR="$(brew --prefix)/etc/bash_completion.d";
	source "$(brew --prefix)/etc/profile.d/bash_completion.sh";
elif [ -f /etc/bash_completion ]; then
	source /etc/bash_completion;
fi;

# Enable tab completion for `g` by marking it as an alias for `git`
if type _git &> /dev/null; then
	complete -o default -o nospace -F _git g;
fi;

# Add tab completion for SSH hostnames based on ~/.ssh/config, ignoring wildcards
[ -e "$HOME/.ssh/config" ] && complete -o "default" -o "nospace" -W "$(grep "^Host" ~/.ssh/config | grep -v "[?*]" | cut -d " " -f2- | tr ' ' '\n')" scp sftp ssh;

# Add tab completion for `defaults read|write NSGlobalDomain`
# You could just use `-g` instead, but I like being explicit
complete -W "NSGlobalDomain" defaults;

# Add `killall` tab completion for common apps
complete -o "nospace" -W "Contacts Calendar Dock Finder Mail Safari iTunes SystemUIServer Terminal Twitter" killall;

# Add `~/.rd/bin` to the `$PATH` if not already present
if ! echo $PATH | grep -q ".rd/bin"; then
### MANAGED BY RANCHER DESKTOP START (DO NOT EDIT)
export PATH="/Users/abuxton/.rd/bin:$PATH"
### MANAGED BY RANCHER DESKTOP END (DO NOT EDIT)
fi;

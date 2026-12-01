# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
    source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
# if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
#   source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
# fi
# if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-$(whoami).zsh" ]]; then
#   source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-$(whoami).zsh"
# fi

# If you come from bash you might have to change your $PATH.
export PATH=$HOME/bin:/usr/local/bin:$PATH

# Path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time oh-my-zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="powerlevel10k/powerlevel10k"
#ZSH_THEME="robbyrussell"
#ZSH_THEME="random"
#ZSH_THEME="simple"
#ZSH_THEME="ys"

SHOW_AWS_PROMPT=true

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in ~/.oh-my-zsh/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment the following line to disable bi-weekly auto-update checks.
# DISABLE_AUTO_UPDATE="true"

# Uncomment the following line to automatically update without prompting.
# DISABLE_UPDATE_PROMPT="true"

# Uncomment the following line to change how often to auto-update (in days).
# export UPDATE_ZSH_DAYS=13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS=true

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
HIST_STAMPS="dd/mm/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in ~/.oh-my-zsh/plugins/*
# Custom plugins may be added to ~/.oh-my-zsh/custom/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(
	aliases
	alias-finder
    ansible
    aws
	brew
    docker
	docker-compose
	dotenv
    git
	gh
    gcloud
	golang
    helm
	hitchhiker
    jq
	iterm2
    kubectl
	macos
	mongo-atlas
	mongocli
	nomad
	podman
	pyenv
	rust
    terraform
	tmux
	tmuxinator
    thefuck
    vagrant
    vault
    vscode
    z
  claude
  codex
  #gemini  # no oh-my-zsh plugin exists yet; re-enable when one is added under custom/plugins
)
export ZSH_PLUGINS=$plugins
fpath=(~/.zsh.d/ $fpath)
source $ZSH/oh-my-zsh.sh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='mvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch x86_64"

# Set personal aliases, overriding those provided by oh-my-zsh libs,
# plugins, and themes. Aliases can be placed here, though oh-my-zsh
# users are encouraged to define aliases within the ZSH_CUSTOM folder.
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"
# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.

[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

for file in ~/.{path,exports,aliases,functions,extras,osx}; do
    [ -r "${file}" ] && [ -f "${file}" ] && source "${file}";
done;
unset file;

# Load modular functions from ~/.functions.d/
for func_file in ~/.functions.d/*.sh; do
    [ -r "${func_file}" ] && [ -f "${func_file}" ] && source "${func_file}";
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

# Load context-specific profile files (in explicit order)
# These files configure language managers, cloud CLIs, and development tools
# Profile sourcing order:
#   0. Homebrew first, so language-manager shims (pyenv, rbenv) prepended later win over brew binaries
#   1. Language managers (python, ruby, go, rust) - need to be available before tools
#   2. Cloud platform CLIs (aws, azure, gcloud)
#   3. DevOps/container tools (docker, kubernetes, rancher, vagrant)
#   4. Package managers (node/npm)
#   5. Development platforms (openai, claude, instruqt, vscode)
for profile in ~/.{brew,python,ruby,go,rust,node,perl,aws,azure,gcloud,docker,kubernetes,vault,terraform}_profile; do
  [ -r "$profile" ] && [ -f "$profile" ] && source "$profile";
done
unset profile

# Load additional optional profiles (these are supplementary, failures won't break setup)
for optional_profile in ~/.{openai,claude,instruqt,bob,vscode,atlasssian,hashicorp,rancher,vagrant,github}_profile; do
  _skip_profile "$optional_profile" && continue
  [ -r "$optional_profile" ] && [ -f "$optional_profile" ] && source "$optional_profile";
done
unset optional_profile _skip_profiles
unset -f _skip_profile

test -e "${HOME}/.iterm2_shell_integration.zsh" && source "${HOME}/.iterm2_shell_integration.zsh"

typeset -g POWERLEVEL9K_INSTANT_PROMPT=off

source ${ZSH}/custom/themes/powerlevel10k/powerlevel10k.zsh-theme
#source $(brew --prefix)/opt/powerlevel10k/powerlevel10k.zsh-theme

# cheat.sh support
export CHTSH_CONF='~/.cht.sh.conf'

if [[ -o interactive && "$TERM_PROGRAM" != vscode && -z "$VSCODE_INJECTION" ]];  then
    print -P -- '%F{cyan}Starting interactive session...%f'
	if (( $+aliases[kgaa] )); then
		print -P -- '%F{green}Reviewing K8s resources%f'
		KUBECTL_CURRENT_CONTEXT=$(kubectl config current-context)
		print -Pn -- '%F{green}Current Kubernetes context:%f '
		printf '%s\n\n' "$KUBECTL_CURRENT_CONTEXT"
		kgaa
	fi
    if (( $+aliases[docker-psa] )); then
        print -P -- $'\n%F{cyan}Reviewing Docker resources%f\n'
        docker-psa
    fi
	if (( $+aliases[vgs] )); then
		print -P -- $'\n%F{magenta}Reviewing Vagrant guests%f\n'
		vgs
	fi
	if command -v archey >/dev/null 2>&1; then
	# Lean archey banner (no network lookups); run `sysinfo` for the full report
	    print -P -- $'\n%F{cyan}Reviewing OSX system information%f\n'
		print -P -- $'%F{green}Lean archey banner (no network lookups); run sysinfo() for the full report%f\n'
	    archey
	fi
	if (( $+functions[clocks] )); then
	    print -P -- $'\n%F{yellow}Reviewing timezones%f\n'
	    clocks
	fi

fi

#BMOTD # Bob quote of the day

#https://github.com/junegunn/fzf#using-homebrew
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

### MANAGED BY RANCHER DESKTOP START (DO NOT EDIT)
export PATH="/Users/abuxton/.rd/bin:$PATH"
### MANAGED BY RANCHER DESKTOP END (DO NOT EDIT)

#!/usr/bin/env bash
# ============================================================================
# Opt-in macOS preference deployment
# ============================================================================
#
# .macos is kept as the source of truth, but this wrapper applies it in
# reviewable phases. Every phase is validated before the next phase starts:
#
#   security -> UI -> power -> Finder -> Safari -> Spotlight
#   -> development tools -> applications
#
# The wrapper provides the safe boundary:
#
#   macos-setup.sh --dry-run     Pre-flight checks, then print each phase
#   macos-setup.sh --do-nothing  Print each phase and pause for manual work
#   macos-setup.sh --apply       Back up, execute and validate every phase
#
# Dry-run is an audit preview, not a simulation: commands inside .macos are
# not executed. Only read-only probes run (OS version, permissions, current
# firewall state).
#
# Safety rails in --apply mode:
#   * pre-flight blockers (not macOS, missing Full Disk Access) stop the run
#     before anything changes
#   * interactive confirmation unless --yes is given
#   * every `defaults` domain a phase touches is exported to a timestamped
#     backup directory with a generated restore.sh
#   * a failing command is reported and the rest of the phase still runs, but
#     the run stops before the next phase (use --keep-going to continue)
# ============================================================================

set -euo pipefail

DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly DOTFILES_DIR
MACOS_SCRIPT="$DOTFILES_DIR/.macos"
readonly MACOS_SCRIPT
readonly FIREWALL_CLI="/usr/libexec/ApplicationFirewall/socketfilterfw"
MODE="dry-run"
ASSUME_YES=false
KEEP_GOING=false
TEMP_DIR=""
BACKUP_DIR=""
SUDO_KEEPALIVE_PID=""
FAILED_PHASES=()
PHASES=(
  security
  ui
  power
  finder
  safari
  spotlight
  development-tools
  applications
)
SELECTED_PHASES=()
# Phases that write sandboxed or TCC-protected preferences
# (com.apple.universalaccess, Safari, Mail) and need Full Disk Access.
readonly FDA_PHASES=" ui safari applications "

show_help() {
  cat <<'EOF'
Opt-in macOS preference deployment

USAGE:
  macos-setup.sh [--dry-run | --do-nothing | --apply] [OPTIONS]

MODES:
  --dry-run       Run read-only pre-flight checks and print every phase (default)
  --do-nothing    Print each phase and pause so you can apply it by hand
  --apply         Back up affected preferences, then execute and validate phases

OPTIONS:
  --phase NAME    Only handle NAME (repeatable). Phases always run in order.
  --yes, -y       Skip the --apply confirmation prompt
  --keep-going    Continue to the next phase after a phase reports failures
  --help, -h      Show this help

PHASES:
  security, ui, power, finder, safari, spotlight,
  development-tools, applications

Backups are written to ${MACOS_SETUP_BACKUP_DIR:-~/.macos-backups}/<timestamp>/
together with a restore.sh that re-imports the saved preferences.
EOF
}

log() { printf '%s\n' "$*"; }
warn() { printf 'WARN: %s\n' "$*" >&2; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

is_selected_phase() {
  local wanted="$1" phase
  for phase in "${SELECTED_PHASES[@]}"; do
    [[ "$phase" == "$wanted" ]] && return 0
  done
  return 1
}

is_known_phase() {
  local wanted="$1" phase
  for phase in "${PHASES[@]}"; do
    [[ "$phase" == "$wanted" ]] && return 0
  done
  return 1
}

# ----------------------------------------------------------------------------
# Pre-flight (read-only)
# ----------------------------------------------------------------------------

# Returns 0 with access, 1 without, 2 when it cannot be determined.
full_disk_access_status() {
  local probe="$HOME/Library/Safari"
  [[ -d "$probe" ]] || return 2
  if /bin/ls "$probe" >/dev/null 2>&1; then
    return 0
  fi
  return 1
}

needs_full_disk_access() {
  local phase
  for phase in "${SELECTED_PHASES[@]}"; do
    [[ "$FDA_PHASES" == *" $phase "* ]] && return 0
  done
  return 1
}

firewall_state() {
  if [[ -x "$FIREWALL_CLI" ]]; then
    "$FIREWALL_CLI" --getglobalstate 2>/dev/null || printf 'unknown\n'
  else
    printf 'socketfilterfw not found\n'
  fi
}

# Prints a report; returns the number of blockers for --apply/--do-nothing.
preflight() {
  local blockers=0 fda_rc=0

  log '==> pre-flight'
  if [[ "$(uname -s)" != "Darwin" ]]; then
    log '  [blocker] not running on macOS'
    return 1
  fi
  log "  macOS:     $(sw_vers -productVersion) ($(sw_vers -buildVersion)), $(uname -m)"
  log "  terminal:  ${TERM_PROGRAM:-unknown}"
  log "  firewall:  $(firewall_state)"
  log "  phases:    ${SELECTED_PHASES[*]}"

  if sudo -n true 2>/dev/null; then
    log '  sudo:      cached credentials available'
  else
    log '  sudo:      password will be requested once before applying'
  fi

  full_disk_access_status || fda_rc=$?
  case "$fda_rc" in
    0) log '  disk:      Full Disk Access granted' ;;
    2) log '  disk:      Full Disk Access could not be determined' ;;
    *)
      if needs_full_disk_access; then
        log "  [blocker] Full Disk Access is missing for ${TERM_PROGRAM:-this terminal}."
        log '            ui/safari/applications write sandboxed preferences and fail without it.'
        log '            Grant it in System Settings > Privacy & Security > Full Disk Access,'
        log '            restart the terminal, or skip those phases with --phase.'
        blockers=$((blockers + 1))
      else
        log '  disk:      Full Disk Access missing (not needed for selected phases)'
      fi
      ;;
  esac

  if [[ "${TERM_PROGRAM:-}" == "Apple_Terminal" ]] && is_selected_phase development-tools; then
    log '  note:      development-tools retheme Terminal.app windows; applications will'
    log '             not restart Terminal.app because this script is running in it.'
  fi

  return "$blockers"
}

# ----------------------------------------------------------------------------
# Fragment extraction
# ----------------------------------------------------------------------------

extract_section() {
  local title="$1"
  awk -v title="$title" '
    BEGIN { pattern = "^# " title "[[:space:]]*#" }
    $0 ~ pattern { in_section = 1 }
    in_section { print }
    in_section && saw_body && $0 ~ /^###############################################################################/ {
      exit
    }
    in_section && $0 !~ /^#/ && $0 !~ /^[[:space:]]*$/ {
      saw_body = 1
    }
  ' "$MACOS_SCRIPT"
}

extract_preamble() {
  awk '
    NR > 2 && /^###############################################################################/ { exit }
    NR > 2 { print }
  ' "$MACOS_SCRIPT"
}

append_section_if_present() {
  local title="$1"
  shift
  local path

  for path in "$@"; do
    if [[ -e "$path" ]]; then
      extract_section "$title"
      return 0
    fi
  done
  return 0
}

# Writes the phase's commands from .macos to $output (no wrapper scaffolding).
write_phase() {
  local phase="$1"
  local output="$2"

  : >"$output"
  case "$phase" in
    security)
      extract_preamble >>"$output"
      extract_section "Security" >>"$output"
      ;;
    ui)
      extract_section "General UI/UX" >>"$output"
      extract_section "Trackpad, mouse, keyboard, Bluetooth accessories, and input" >>"$output"
      extract_section "Screen" >>"$output"
      extract_section "Dock, Dashboard, and hot corners" >>"$output"
      ;;
    power)
      extract_section "Energy saving" >>"$output"
      ;;
    finder)
      extract_section "Finder" >>"$output"
      ;;
    safari)
      extract_section "Safari & WebKit" >>"$output"
      ;;
    spotlight)
      extract_section "Spotlight" >>"$output"
      ;;
    development-tools)
      extract_section "Terminal & iTerm 2" >>"$output"
      extract_section "Activity Monitor" >>"$output"
      ;;
    applications)
      extract_section "Mail" >>"$output"
      extract_section "Time Machine" >>"$output"
      extract_section "Address Book, Dashboard, iCal, TextEdit, and Disk Utility" >>"$output"
      extract_section "Mac App Store" >>"$output"
      extract_section "Photos" >>"$output"
      extract_section "Messages" >>"$output"
      append_section_if_present "Google Chrome & Google Chrome Canary" \
        "/Applications/Google Chrome.app" \
        "/Applications/Google Chrome Canary.app" >>"$output"
      append_section_if_present "GPGMail 2" \
        "$HOME/Library/Mail/Bundles/GPGMail.mailbundle" \
        "/Library/Mail/Bundles/GPGMail.mailbundle" >>"$output"
      append_section_if_present "Opera & Opera Developer" \
        "/Applications/Opera.app" \
        "/Applications/Opera Developer.app" >>"$output"
      append_section_if_present "SizeUp.app" \
        "/Applications/SizeUp.app" >>"$output"
      append_section_if_present "Sublime Text" \
        "/Applications/Sublime Text.app" \
        "$DOTFILES_DIR/init/Preferences.sublime-settings" >>"$output"
      append_section_if_present "Spectacle.app" \
        "/Applications/Spectacle.app" \
        "$DOTFILES_DIR/init/spectacle.json" >>"$output"
      append_section_if_present "Transmission.app" \
        "/Applications/Transmission.app" >>"$output"
      extract_section "Kill affected applications" >>"$output"
      ;;
    *)
      printf 'Unknown phase: %s\n' "$phase" >&2
      return 2
      ;;
  esac
}

# Wraps a phase body so a failing command is reported and counted instead of
# aborting half-way through the phase. The fragment exits non-zero if any
# command failed, which stops the wrapper before the next phase.
write_runnable() {
  local body="$1"
  local output="$2"

  {
    cat <<'EOF'
set -uo pipefail
__macos_failures=0
__macos_on_error() {
  printf '  ! exit %s: %s\n' "$1" "$2" >&2
  __macos_failures=$((__macos_failures + 1))
}
trap '__macos_on_error "$?" "$BASH_COMMAND"' ERR

EOF
    cat "$body"
    cat <<'EOF'

trap - ERR
if ((__macos_failures > 0)); then
  printf '  %s command(s) failed in this phase.\n' "$__macos_failures" >&2
  exit 1
fi
exit 0
EOF
  } >"$output"
}

# ----------------------------------------------------------------------------
# Backups
# ----------------------------------------------------------------------------

init_backup_dir() {
  local root="${MACOS_SETUP_BACKUP_DIR:-$HOME/.macos-backups}"
  BACKUP_DIR="$root/$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$BACKUP_DIR"
  chmod 700 "$BACKUP_DIR"
  cat >"$BACKUP_DIR/restore.sh" <<'EOF'
#!/usr/bin/env bash
# Re-import preferences exported by macos-setup.sh before it changed them.
# Review before running; log out and back in afterwards.
set -uo pipefail
cd "$(dirname "$0")"
EOF
  chmod +x "$BACKUP_DIR/restore.sh"
}

# Exports every `defaults write` domain referenced in a phase body.
backup_phase() {
  local phase="$1"
  local body="$2"
  local dir="$BACKUP_DIR/$phase"
  local line host domain file name

  mkdir -p "$dir"
  printf '\n# --- %s\n' "$phase" >>"$BACKUP_DIR/restore.sh"

  while IFS= read -r line; do
    host=""
    [[ "$line" == *"-currentHost"* ]] && host="-currentHost"
    domain="${line##* }"
    domain="${domain%\"}"
    domain="${domain#\"}"
    domain="${domain/#\~/$HOME}"

    if [[ "$domain" == /* ]]; then
      # Path domains (e.g. /Library/Preferences/...): copy the plist itself.
      [[ -f "$domain.plist" ]] || continue
      name="$(printf '%s' "$domain" | tr '/' '_')"
      file="$dir/${name#_}.plist"
      if cp "$domain.plist" "$file" 2>/dev/null; then
        printf 'sudo cp %q %q\n' "$phase/${file##*/}" "$domain.plist" >>"$BACKUP_DIR/restore.sh"
      fi
      continue
    fi

    file="$dir/${domain}${host:+.currentHost}.plist"
    # shellcheck disable=SC2086 # $host is intentionally empty or one flag
    if defaults $host export "$domain" "$file" 2>/dev/null; then
      printf 'defaults %s import %q %q\n' "$host" "$domain" "$phase/${file##*/}" >>"$BACKUP_DIR/restore.sh"
    else
      # Absent or unreadable before the change. Never auto-delete on restore:
      # an unreadable (permission-protected) domain is not an empty one.
      printf '# %s was absent or unreadable; to reset it: defaults %s delete %q\n' \
        "$domain" "$host" "$domain" >>"$BACKUP_DIR/restore.sh"
    fi
  done < <(grep -E '^[[:space:]]*(sudo[[:space:]]+)?defaults[[:space:]]+(-currentHost[[:space:]]+)?write[[:space:]]' "$body" \
    | grep -oE 'defaults[[:space:]]+(-currentHost[[:space:]]+)?write[[:space:]]+("[^"]+"|[^[:space:]]+)' \
    | sort -u)

  case "$phase" in
    power) pmset -g custom >"$dir/pmset-custom.txt" 2>/dev/null || true ;;
    security) firewall_state >"$dir/firewall-state.txt" ;;
  esac
}

# ----------------------------------------------------------------------------
# Validation
# ----------------------------------------------------------------------------

validation_command() {
  case "$1" in
    security)
      printf '%s\n' "$FIREWALL_CLI --getglobalstate (expects State = 1 or 2)"
      ;;
    ui)
      printf '%s\n' 'defaults read NSGlobalDomain AppleShowScrollBars'
      ;;
    power)
      printf '%s\n' 'pmset -g custom'
      ;;
    finder)
      printf '%s\n' 'defaults read com.apple.finder AppleShowAllFiles'
      ;;
    safari)
      printf '%s\n' 'defaults read com.apple.Safari IncludeDevelopMenu'
      ;;
    spotlight)
      printf '%s\n' 'defaults read com.apple.spotlight orderedItems'
      ;;
    development-tools)
      printf '%s\n' 'defaults read com.apple.terminal SecureKeyboardEntry'
      ;;
    applications)
      printf '%s\n' 'defaults read com.apple.TimeMachine DoNotOfferNewDisksForBackup'
      ;;
  esac
}

validate_phase() {
  local phase="$1"
  case "$phase" in
    security) "$FIREWALL_CLI" --getglobalstate | grep -Eq 'State = [12]' ;;
    ui) defaults read NSGlobalDomain AppleShowScrollBars >/dev/null ;;
    power) pmset -g custom >/dev/null ;;
    finder) defaults read com.apple.finder AppleShowAllFiles >/dev/null ;;
    safari) defaults read com.apple.Safari IncludeDevelopMenu >/dev/null ;;
    spotlight) defaults read com.apple.spotlight orderedItems >/dev/null ;;
    development-tools) defaults read com.apple.terminal SecureKeyboardEntry >/dev/null ;;
    applications) defaults read com.apple.TimeMachine DoNotOfferNewDisksForBackup >/dev/null ;;
    *) printf 'Unknown phase: %s\n' "$phase" >&2; return 2 ;;
  esac
}

# ----------------------------------------------------------------------------
# Execution
# ----------------------------------------------------------------------------

start_sudo_keepalive() {
  log 'Administrator access is needed for firewall, power and login-window settings.'
  sudo -v
  # Refresh the sudo timestamp until this wrapper exits, so no phase stalls on
  # a password prompt half-way through.
  while true; do
    sudo -n true
    sleep 50
    kill -0 "$$" || exit
  done 2>/dev/null &
  SUDO_KEEPALIVE_PID=$!
}

cleanup() {
  if [[ -n "$SUDO_KEEPALIVE_PID" ]]; then
    kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
  fi
  if [[ -n "$TEMP_DIR" ]]; then
    rm -rf "$TEMP_DIR"
  fi
}

confirm_apply() {
  [[ "$ASSUME_YES" == true ]] && return 0
  if [[ ! -t 0 ]]; then
    die '--apply needs an interactive terminal to confirm; pass --yes to skip the prompt.'
  fi
  printf '\nThis will change system and user preferences for phases: %s\n' "${SELECTED_PHASES[*]}"
  printf 'Review the plan first with: %s --dry-run\n' "$0"
  local reply
  read -r -p "Type 'apply' to continue: " reply
  [[ "$reply" == "apply" ]] || die 'Aborted; nothing was changed.'
}

show_phase_plan() {
  local phase="$1"
  local body="$2"

  printf '\n==> %s\n' "$phase"
  printf 'Commands:\n'
  cat "$body"
  printf 'Validation: %s\n' "$(validation_command "$phase")"
}

run_phase() {
  local phase="$1"
  local body="$TEMP_DIR/${phase}.body.sh"
  local fragment="$TEMP_DIR/${phase}.sh"
  local rc=0

  write_phase "$phase" "$body"
  if ! grep -qvE '^[[:space:]]*(#.*)?$' "$body"; then
    printf 'Phase %s produced no commands.\n' "$phase" >&2
    return 1
  fi
  bash -n "$body"

  case "$MODE" in
    apply)
      printf '\n==> Applying %s\n' "$phase"
      backup_phase "$phase" "$body"
      write_runnable "$body" "$fragment"
      (cd "$DOTFILES_DIR" && bash "$fragment") || rc=$?
      if ((rc != 0)); then
        FAILED_PHASES+=("$phase")
        warn "phase $phase reported failures (see '!' lines above)."
        [[ "$KEEP_GOING" == true ]] || return 1
      fi
      if validate_phase "$phase"; then
        printf 'Validated %s\n' "$phase"
      else
        FAILED_PHASES+=("$phase")
        warn "validation failed for $phase: $(validation_command "$phase")"
        [[ "$KEEP_GOING" == true ]] || return 1
      fi
      ;;
    dry-run)
      show_phase_plan "$phase" "$body"
      ;;
    do-nothing)
      show_phase_plan "$phase" "$body"
      read -r -p "Complete the ${phase} phase manually, then press Enter: "
      if validate_phase "$phase"; then
        printf 'Validated %s\n' "$phase"
      else
        warn "validation failed for $phase: $(validation_command "$phase")"
        return 1
      fi
      ;;
  esac
}

main() {
  local requested=()
  while (($#)); do
    case "$1" in
      --dry-run) MODE="dry-run" ;;
      --do-nothing) MODE="do-nothing" ;;
      --apply) MODE="apply" ;;
      --yes|-y) ASSUME_YES=true ;;
      --keep-going) KEEP_GOING=true ;;
      --phase)
        [[ $# -ge 2 ]] || die '--phase needs a phase name.'
        is_known_phase "$2" || die "Unknown phase: $2"
        requested+=("$2")
        shift
        ;;
      --phase=*)
        is_known_phase "${1#*=}" || die "Unknown phase: ${1#*=}"
        requested+=("${1#*=}")
        ;;
      --help|-h) show_help; return 0 ;;
      *) printf 'Unknown option: %s\n' "$1" >&2; show_help >&2; return 2 ;;
    esac
    shift
  done

  # Keep the canonical order regardless of the order --phase was given in.
  local phase wanted
  for phase in "${PHASES[@]}"; do
    if ((${#requested[@]} == 0)); then
      SELECTED_PHASES+=("$phase")
      continue
    fi
    for wanted in "${requested[@]}"; do
      if [[ "$wanted" == "$phase" ]]; then
        SELECTED_PHASES+=("$phase")
        break
      fi
    done
  done

  bash -n "$MACOS_SCRIPT"

  TEMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/macos-setup.XXXXXX")"
  trap cleanup EXIT

  local blockers=0
  preflight || blockers=$?
  if [[ "$MODE" != "dry-run" ]] && ((blockers > 0)); then
    die "pre-flight found $blockers blocker(s); nothing was changed."
  fi

  if [[ "$MODE" == "apply" ]]; then
    confirm_apply
    init_backup_dir
    log "Backing up affected preferences to $BACKUP_DIR"
    start_sudo_keepalive
  fi

  local status=0
  for phase in "${SELECTED_PHASES[@]}"; do
    if ! run_phase "$phase"; then
      status=1
      break
    fi
  done

  if [[ "$MODE" == "apply" ]]; then
    printf '\nBackup and restore script: %s/restore.sh\n' "$BACKUP_DIR"
    if ((${#FAILED_PHASES[@]} > 0)); then
      warn "phases with failures: ${FAILED_PHASES[*]}"
      status=1
    fi
    if ((status != 0)) && [[ "$KEEP_GOING" != true ]]; then
      warn 'Stopped before the next phase. Fix the issue, then resume with --phase.'
    fi
  fi
  return "$status"
}

main "$@"

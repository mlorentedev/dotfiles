# ~/.bashrc: executed by bash(1) for non-login shells.

# Optional startup profiling. Enable with: DOTFILES_PROFILE=1 bash -i -c exit
# Bash has no built-in profiler — emit timestamped xtrace to a tmp file.
if [[ -n "${DOTFILES_PROFILE:-}" ]]; then
    PS4='+ $EPOCHREALTIME ${BASH_SOURCE}:${LINENO}: '
    exec 3>&2 2>"/tmp/bashrc-profile.$$.log"
    set -x
fi

# PATH's head before the interactive check: bash run by sshd for a command
# sources this file non-interactively and stops at the return below (#2013 W2b).
# shellcheck source=/dev/null
if [ -f "$HOME/.zsh/path.sh" ]; then . "$HOME/.zsh/path.sh"; fi

# ==========================
#    INTERACTIVE CHECK
# ==========================
[[ $- != *i* ]] && return

# ==========================
#    HISTORY & DISPLAY
# ==========================
HISTCONTROL=ignoreboth
HISTSIZE=1000
HISTFILESIZE=2000
shopt -s histappend
shopt -s checkwinsize

# Prompt Configuration
case "$TERM" in
    xterm-color|*-256color) color_prompt=yes ;;
esac

if [[ $color_prompt == yes ]]; then
    PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
else
    PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi
unset color_prompt

# Color Support
if command -v dircolors >/dev/null; then
    eval "$(dircolors -b ~/.dircolors 2>/dev/null || dircolors -b)"
    alias ls='ls --color=auto'
    alias grep='grep --color=auto'
fi
# ==========================
#       ENVIRONMENT
# ==========================
export EDITOR=nano
# Base Directories (ADR-025): sourced from the generated paths.sh — source of
# truth is env-contract.json (defaults) + ~/.config/dotfiles/machine.json
# (per-machine overrides), rendered by `dotf env generate`. DOTFILES_DIR is
# bootstrapped first because it locates the file. Must be set before secrets.
export DOTFILES_DIR="${DOTFILES_DIR:-$HOME/.dotfiles}"
# Zero-touch: auto-render paths.sh on first run when missing and dotf is on PATH
# (a fresh machine self-configures without a manual `dotf env generate`). Silent +
# best-effort; the bootstrap fallback below covers any failure.
if [ ! -f "$DOTFILES_DIR/paths.sh" ] && command -v dotf >/dev/null 2>&1; then
    dotf env generate >/dev/null 2>&1 || true
fi
if [ -f "$DOTFILES_DIR/paths.sh" ]; then
    . "$DOTFILES_DIR/paths.sh"
else
    # Bootstrap fallback (paths.sh not generated yet): contract defaults inline,
    # conditional so a later source wins. A relocated repo/vault is picked up
    # once `dotf env generate` renders machine.json.
    export DOTFILES_REPO_DIR="${DOTFILES_REPO_DIR:-$HOME/Projects/dotfiles}"
    export CLAUDE_CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
    export SCRIPTS_DIR="${SCRIPTS_DIR:-$DOTFILES_DIR/scripts}"
    export AGY_HOME="${AGY_HOME:-$HOME/.gemini/antigravity-cli}"
    export COPILOT_HOME="${COPILOT_HOME:-$HOME/.copilot}"
    export OPENCODE_HOME="${OPENCODE_HOME:-$HOME/.config/opencode}"
fi

# Telemetry suppression (prevents agent prompts and unnecessary analytics network calls)
export ASTRO_TELEMETRY_DISABLED=1
export DO_NOT_TRACK=1

# AI provider endpoints — NaN community (primary, OpenAI-compatible).
# API key in $NAN_API_KEY - injected on demand via `dotf secrets run` (see below), not the ambient shell.
export NAN_BASE_URL="https://api.nan.builders/v1"

# Secrets are NOT auto-loaded into the ambient shell (ADR-028 "not always
# exposed"). On demand: `dotf secrets run -- <cmd>` injects the decrypted secrets
# into that child process only, so a key lives in the agent's process and never
# in this shell. Recursion-safe: dotf resolves the real binary on PATH, not this
# function.
#
# Each wrapper is scoped with `--only`, and the scope is load-bearing. The
# unscoped form resolved the WHOLE registry on every launch — deliberate parity
# with the old ambient export, and free while every secret was age-backed, which
# is a local decrypt in milliseconds. After the Bitwarden migration (#961) each
# resolution is a `bw` shell-out at ~1.5s, so an unscoped launch paid ~45s of
# latency before the agent started, and died on the first locked entry even when
# the agent had no use for it (#976). Scoping is least privilege and startup
# time at once.
#
# THE GUARD MUST NOT DEPEND ON $PATH. It runs here, but `~/.local/bin` — where
# dotf lives — is prepended ~40 lines below. So `command -v dotf` succeeds only
# when the parent process happened to export it already.
#
# Measured 2026-08-27: a terminal with a clean PATH skipped this whole block, so
# `pi` and `opencode` were never wrapped, ran without their injected credentials,
# and reported "No models available" — silently, because a guard that fails says
# nothing. A shell that inherited a good PATH worked, which is why it looked
# intermittent and could not be reproduced from an already-configured shell.
#
# Only the GUARD is evaluated at source time; the function BODY runs at call
# time, when PATH is complete and plain `dotf` resolves normally.
if command -v dotf >/dev/null 2>&1 || [ -x "$HOME/.local/bin/dotf" ]; then
    # Every token here must be a live registry id: `--only` fails loud on an
    # unknown one, so a stale name does not degrade the launch, it prevents it.
    # OLLAMA_API_KEY was listed for a provider slot whose registry entry was
    # never created, and opencode had stopped starting on both shells as a result.
    # herdr identifies an agent by the FOREGROUND process of the pane terminal,
    # and the wrapper makes that process `dotf`: `dotf secrets run` hands the
    # agent its own pty, so the pane shows a `dotf secrets run -- ...` process
    # and herdr reports agent: null (#2813). HERDR_AGENT names the agent for
    # herdr's process detection. It goes ON THE COMMAND, never in an `export`
    # and never inside dotf: herdr reads the environment the foreground process
    # was EXEC'd with (Linux /proc/PID/environ, macOS KERN_PROCARGS2), so a
    # variable set after exec is invisible to it, and an export would mislabel
    # every later command in this shell. Each value is herdr's canonical agent
    # id, which is also the key rows_by_agent uses in ai/herdr/config.toml.
    opencode() { HERDR_AGENT=opencode dotf secrets run --only NAN_API_KEY,OPENROUTER_API_KEY,OPENAI_API_KEY -- opencode "$@"; }
    pi() { HERDR_AGENT=pi dotf secrets run --only NAN_API_KEY,OPENROUTER_API_KEY -- pi "$@"; }
    # agy is deliberately NOT wrapped. It authenticates with its own stored
    # credentials and reads no variable this registry exposes — verified against
    # both its settings files and the strings of the binary itself. Wrapping it
    # injected nothing and cost a full registry resolution per launch.
fi
export APPS_HOME="$HOME/Applications"
export NINJA_HOME="$HOME/.console-ninja"

# Tool Versions (single source of truth)
[[ -f "$DOTFILES_DIR/versions.conf" ]] && . "$DOTFILES_DIR/versions.conf"

# Tool Homes (constructed from versions.conf), exported only when the
# directory exists. A JAVA_HOME naming a directory that is not there breaks
# macOS's /usr/bin/java stub, and on a machine whose toolchains come from mise
# (ADR-044) none of these exist (#2013 F-041). The same rule as .zshrc.
_dotfiles_home() { [[ -d "$2" ]] && export "$1=$2"; }
_dotfiles_home JAVA_HOME "$APPS_HOME/jdk-${JAVA_VERSION}"
_dotfiles_home MAVEN_HOME "$APPS_HOME/apache-maven-${MAVEN_VERSION}"
_dotfiles_home MINIKUBE_HOME "$APPS_HOME/minikube-${MINIKUBE_VERSION}"
_dotfiles_home GO_HOME "$APPS_HOME/go-${GO_VERSION}"
unset -f _dotfiles_home

# ==========================
#    PATH CONFIGURATION
# ==========================
# PATH is only ever prepended to, never replaced: it arrives from the login
# shell, the desktop session or the OS (/etc/paths on macOS, environment.d on
# Linux), and an rc that resets it drops whatever those added (#2013 W6).

# Homebrew (macOS): its shellenv when brew is installed, Apple Silicon or Intel,
# and not already loaded. A nested shell inherits HOMEBREW_PREFIX with the PATH
# shellenv built, so it does not run brew again.
if [[ -z "${HOMEBREW_PREFIX:-}" ]]; then
    for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        [[ -x "$_brew" ]] && eval "$("$_brew" shellenv)" && break
    done
    unset _brew
fi

# Prepend Tool Paths (priority over system), for the homes that exist
[[ -n "${JAVA_HOME:-}" ]] && export PATH="$JAVA_HOME/bin:$PATH"
[[ -n "${MAVEN_HOME:-}" ]] && export PATH="$MAVEN_HOME/bin:$PATH"
[[ -n "${MINIKUBE_HOME:-}" ]] && export PATH="$MINIKUBE_HOME:$PATH"
[[ -n "${GO_HOME:-}" ]] && export PATH="$GO_HOME/bin:$PATH"
export PATH="$HOME/go/bin:$PATH"
export PATH="$NINJA_HOME/.bin:$PATH"
export PATH="$DOTFILES_DIR/scripts:$PATH"

# Prepend User Local Bin (highest priority)
export PATH="$HOME/.local/bin:$PATH"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"



# ==========================
#        ALIASES
# ==========================
if [ -f ~/.bash_aliases ]; then
    source ~/.bash_aliases
fi



# AI Tool Aliases
alias g='agy'
alias c='claude'
# hr: herdr, the terminal cockpit for agent panes and worktrees (h is helm).
alias hr='herdr'
# GitHub Copilot CLI: cop -> interactive agent; cops -> single-shot prompt with
# --allow-all-tools (required by the CLI for -p mode). Same pair as aliases.zsh
# and profile.ps1 -- bash had neither (AI-036/#1296).
alias cop='copilot'
cops() { copilot -p "$*" --allow-all-tools -s; }
# --no-sandbox is for the Linux AppImage's Electron sandbox; the macOS CLI
# reads it as a command and fails every call (obsidian 1.14.4). Everywhere
# but darwin, as `dotf vault health` does.
case "$OSTYPE" in darwin*) ;; *) alias obsidian='obsidian --no-sandbox' ;; esac

# Gemini saved-prompt helper `agyp` lives in .zsh/functions.sh (shared bash/zsh,
# sourced below). Named out of the `g*` namespace, which oh-my-zsh's git plugin
# owns: the earlier `gp` and `gpr` names both collided with its aliases.

# qq / qf: bash quick-question wrappers. `_qq_call` lives in .zsh/functions.sh
# (REFACTOR-010, shared with zsh). Bash leaves `foo?` literal when no match
# exists (no zsh-style nomatch error), so no `noglob` wrapper is needed here.
#   qq -> nan/qwen4-35b-a3b           (default daily, multilingual, 262K ctx)
#   qf -> nan/deepseek-v4-flash (long-context 500K)
qq() { _qq_call nan/qwen4-35b-a3b qq "$@"; }
qf() { _qq_call nan/deepseek-v4-flash qf "$@"; }

# oc / ocfull moved to .zsh/functions.sh (REFACTOR-010, shared bash/zsh core).

# dbg: deepseek con reasoning chain VISIBLE (opencode TUI oculta reasoning_content).
# Mirror de .zsh/aliases.zsh. Mismo script subyacente (nan-debug.sh on PATH).
dbg() { nan-debug.sh "$@"; }

# Claude Code - use slash commands inside session:
#   claude
#   > /test src/auth.py
#   > /refactor this function

# ==========================
#    SHELL ENHANCEMENTS
# ==========================
# Portable swiss-army functions (IDEAS-002) — shared with zsh (.zsh/functions.sh)
[ -f ~/.zsh/functions.sh ] && . ~/.zsh/functions.sh

# mise first: the pinned CLIs it installs (direnv, zoxide, ...) reach PATH
# through it (ADR-044, #2013 W2b). Then direnv and zoxide.
command -v mise >/dev/null && eval "$(mise activate bash)"
command -v direnv >/dev/null && eval "$(direnv hook bash)"
command -v zoxide >/dev/null && eval "$(zoxide init bash)"

# Bash Completion
if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
fi
# Terraform completion, from whichever terraform is on PATH (#2013 F-042)
if command -v terraform >/dev/null; then
    complete -o nospace -C "$(command -v terraform)" terraform
fi

# Stop xtrace and surface the profile log path if profiling was enabled
if [[ -n "${DOTFILES_PROFILE:-}" ]]; then
    set +x
    exec 2>&3 3>&-
    echo "bashrc profile written to /tmp/bashrc-profile.$$.log"
fi

# Dotfiles scripts on PATH
export PATH="$HOME/.dotfiles/scripts:$PATH"

# ==========================
# Machine-local overrides (IDEAS-001) — sourced LAST so a machine-specific tweak
# can override anything above. NON-SENSITIVE config only; secrets use the age
# system (sensitive/*.secret.age). See .bashrc.local.example. (gitignored)
[ -r "$HOME/.bashrc.local" ] && [ -f "$HOME/.bashrc.local" ] && . "$HOME/.bashrc.local"

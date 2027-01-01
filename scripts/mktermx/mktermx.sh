#!/usr/bin/env bash
# ==============================================================================
#
#          FILE: mktermx.sh
#         USAGE: ./mktermx.sh
#
#   DESCRIPTION: set up a Termux embedded/robotics workflow.
#                See README.md for details.
#
#  REQUIREMENTS: Termux (Android), git, curl
#        AUTHOR: Oleg Sokolov (Al`Sapsan)
#        GitHub: https://github.com/al-sapsan
#       CREATED: 2026-01-18 17:40:58
#       VERSION: 2.2
#       UPDATED: 2026-12-30
#       LICENSE: MIT License
#       
#      SPDX-License-Identifier: MIT
#      Copyright (c) 2026 Oleg Sokolov (Al`Sapsan)
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

# ==============================================================================
# Colors
# ==============================================================================
RED=$'\033[0;31m'
GREEN=$'\033[0;32m'
YELLOW=$'\033[1;33m'
BLUE=$'\033[0;34m'
MAGENTA=$'\033[0;35m'
CYAN=$'\033[0;36m'
BOLD=$'\033[1m'
NC=$'\033[0m'

# ==============================================================================
# Language state
# ==============================================================================
LANG_CODE="en"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/mktermx"
CONFIG_FILE="$CONFIG_DIR/lang"

# ==============================================================================
# i18n helpers
# ==============================================================================
declare -A MESSAGES_EN=(
  [banner_title]="MKTERMX"
  [banner_sub]="mktermx — Zsh, Vim, Neovim, tools"
  [lang_prompt]="Select interface language:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Invalid choice. Please enter 1 or 2."
  [lang_saved]="Language saved. You can change it later with --lang en|ru."
  [not_termux]="This script is intended for Termux on Android. Continue anyway? [y/N] "
  [aborted]="❌ Aborted. Nothing was changed."
  [step_update]="Updating repositories..."
  [step_packages]="Installing core packages..."
  [step_python]="Installing Python dependencies..."
  [step_node]="Installing Node.js dependencies..."
  [step_tur]="Installing TUR repository..."
  [step_yazi]="Installing Yazi via TUR..."
  [step_zsh]="Configuring Zsh..."
  [step_vim]="Configuring Vim..."
  [step_neovim]="Configuring Neovim..."
  [step_shell]="Changing default shell to Zsh..."
  [step_done]="✅ Step complete: %s"
  [step_failed]="❎ Step failed (continuing): %s"
  [backup_made]="Backed up existing config to: %s"
  [plan_title]="Installation plan"
  [plan_packages]="Core packages to install:"
  [plan_zsh]="Zsh: Oh My Zsh, Powerlevel10k, plugins → ~/.zshrc"
  [plan_vim]="Vim: vim-plug, ~/.vimrc with plugins"
  [plan_nvim]="Neovim: ~/.config/nvim with lazy.nvim"
  [plan_shell]="Default shell → zsh"
  [confirm]="Proceed with installation? [Y/n] "
  [dry_run]="--dry-run: no changes were made."
  [summary_title]="Setup complete"
  [summary_restart]="1. Restart Termux."
  [summary_plug]="2. Open Vim and run :PlugInstall"
  [summary_nvim]="3. Open Neovim — plugins install automatically."
  [summary_p10k]="4. Run 'p10k configure' to set up your prompt."
  [done]="✅ Done."
  [bad_option]="unknown option: %s (try --help)"
  [unexpected_arg]="unexpected argument: %s (this script takes no positional arguments)"
  [bad_lang]="invalid language: %s (expected 'en' or 'ru')"
  [no_tty]="stdin is not a TTY; run interactively"
  [help_usage]="Usage: mktermx [options]"
  [help_desc]="Sets up a Termux workflow: Zsh + Oh My Zsh + Powerlevel10k, Vim with\nvim-plug, Neovim with lazy.nvim, and a set of embedded/robotics tools.\nShows a plan and asks for confirmation before changing anything."
  [help_interactive]="Run interactively. A language menu is shown on first launch\nand the choice is saved for later runs."
  [help_options]="Options:"
  [help_opt_l]="-l, --lang en|ru    Interface language: for Russian type '--lang ru'"
  [help_opt_n]="-n, --dry-run       Show the plan; make no changes"
  [help_opt_f]="-f, --force         Skip confirmation prompt"
  [help_opt_debug]="    --debug         Enable 'set -x' for troubleshooting"
  [help_opt_h]="-h, --help          Show this help and exit 0"
)

declare -A MESSAGES_RU=(
  [banner_title]="MKTERMX"
  [banner_sub]="mktermx — Zsh, Vim, Neovim, утилиты"
  [lang_prompt]="Выберите язык интерфейса:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Неверный выбор. Введите 1 или 2."
  [lang_saved]="Язык сохранён. Изменить можно флагом --lang en|ru."
  [not_termux]="Скрипт рассчитан на Termux (Android). Продолжить? [y/N] "
  [aborted]="❌ Отменено. Ничего не изменено."
  [step_update]="Обновление репозиториев..."
  [step_packages]="Установка основных пакетов..."
  [step_python]="Установка Python-зависимостей..."
  [step_node]="Установка Node.js-зависимостей..."
  [step_tur]="Установка репозитория TUR..."
  [step_yazi]="Установка Yazi через TUR..."
  [step_zsh]="Настройка Zsh..."
  [step_vim]="Настройка Vim..."
  [step_neovim]="Настройка Neovim..."
  [step_shell]="Смена оболочки по умолчанию на Zsh..."
  [step_done]="✅ Шаг выполнен: %s"
  [step_failed]="❎ Шаг не удался (продолжаем): %s"
  [backup_made]="Существующая конфигурация сохранена в: %s"
  [plan_title]="План установки"
  [plan_packages]="Основные пакеты к установке:"
  [plan_zsh]="Zsh: Oh My Zsh, Powerlevel10k, плагины → ~/.zshrc"
  [plan_vim]="Vim: vim-plug, ~/.vimrc с плагинами"
  [plan_nvim]="Neovim: ~/.config/nvim с lazy.nvim"
  [plan_shell]="Оболочка по умолчанию → zsh"
  [confirm]="Начать установку? [Y/n] "
  [dry_run]="--dry-run: изменения не вносились."
  [summary_title]="Установка завершена"
  [summary_restart]="1. Перезапустите Termux."
  [summary_plug]="2. Откройте Vim и выполните :PlugInstall"
  [summary_nvim]="3. Откройте Neovim — плагины установятся автоматически."
  [summary_p10k]="4. Выполните 'p10k configure' для настройки приглашения."
  [done]="✅ Готово."
  [bad_option]="неизвестная опция: %s (см. --help)"
  [unexpected_arg]="не ожидаемый аргумент: %s (скрипт не принимает позиционных аргументов)"
  [bad_lang]="неверный язык: %s (ожидается 'en' или 'ru')"
  [no_tty]="stdin не является TTY; запускайте интерактивно"
  [help_usage]="Использование: mktermx [опции]"
  [help_desc]="Настраивает рабочее окружение Termux: Zsh + Oh My Zsh + Powerlevel10k,\nVim с vim-plug, Neovim с lazy.nvim и набор утилит для embedded/robotics.\nПоказывает план и запрашивает подтверждение перед изменениями."
  [help_interactive]="Запускайте интерактивно. При первом запуске показывается меню языка,\nвыбор сохраняется для последующих запусков."
  [help_options]="Опции:"
  [help_opt_l]="-l, --lang en|ru    Язык интерфейса: для английского '--lang en'"
  [help_opt_n]="-n, --dry-run       Показать план; ничего не менять"
  [help_opt_f]="-f, --force         Пропустить запрос подтверждения"
  [help_opt_debug]="    --debug         Включить 'set -x' для отладки"
  [help_opt_h]="-h, --help          Показать справку и выйти с кодом 0"
)

declare -A MESSAGES=()

# Verify EN and RU tables stay in sync at startup.
check_message_parity() {
  local -a missing_ru=() missing_en=()
  local k
  for k in "${!MESSAGES_EN[@]}"; do
    [ -n "${MESSAGES_RU[$k]+x}" ] || missing_ru+=("$k")
  done
  for k in "${!MESSAGES_RU[@]}"; do
    [ -n "${MESSAGES_EN[$k]+x}" ] || missing_en+=("$k")
  done
  if [ "${#missing_ru[@]}" -gt 0 ]; then
    printf 'WARN: missing RU translations for: %s\n' "${missing_ru[*]}" >&2
  fi
  if [ "${#missing_en[@]}" -gt 0 ]; then
    printf 'WARN: missing EN translations for: %s\n' "${missing_en[*]}" >&2
  fi
}

select_messages() {
  if [ "$LANG_CODE" = "ru" ]; then
    for k in "${!MESSAGES_RU[@]}"; do MESSAGES["$k"]="${MESSAGES_RU[$k]}"; done
  else
    for k in "${!MESSAGES_EN[@]}"; do MESSAGES["$k"]="${MESSAGES_EN[$k]}"; done
  fi
}

t() {
  local key="$1"; shift || true
  local fmt
  if [ -n "${MESSAGES[$key]+x}" ]; then
    fmt="${MESSAGES[$key]}"
  else
    fmt="$key"
  fi
  # shellcheck disable=SC2059
  printf -- "$fmt" "$@"
}

# ==============================================================================
# Language selection & persistence
# ==============================================================================

load_saved_language() {
  if [ -r "$CONFIG_FILE" ]; then
    local saved
    saved=$(cat "$CONFIG_FILE" 2>/dev/null || true)
    case "$saved" in
      en|ru) LANG_CODE="$saved" ;;
    esac
  fi
}

save_language() {
  mkdir -p "$CONFIG_DIR" 2>/dev/null || true
  printf '%s\n' "$LANG_CODE" > "$CONFIG_FILE" 2>/dev/null || true
}

print_banner() {
  echo -e "${CYAN}"
  echo "╔══════════════════════════════════════════════════════════════╗"
  # Pad by display columns, not bytes (UTF-8 aware via ${#var}).
  local title sub
  title="$(t banner_title)"
  sub="$(t banner_sub)"
  printf '║  %s%*s  ║\n' "$title"  $(( 58 - ${#title} )) ""
  printf '║  %s%*s  ║\n' "$sub"    $(( 58 - ${#sub} ))   ""
  echo "╚══════════════════════════════════════════════════════════════╝"
  echo -e "${NC}"
}

interactive_language_menu() {
  if [ -r "$CONFIG_FILE" ] && [ -n "$(cat "$CONFIG_FILE" 2>/dev/null || true)" ]; then
    return 0
  fi
  if [ ! -t 0 ]; then
    return 0
  fi

  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"
  echo -e "${YELLOW}$(t lang_prompt)${NC}"
  echo -e "  ${GREEN}1${NC}) English"
  echo -e "  ${GREEN}2${NC}) Русский"
  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}"

  local choice
  while :; do
    IFS= read -r -p "> " choice || choice="1"
    case "$choice" in
      1) LANG_CODE="en"; break ;;
      2) LANG_CODE="ru"; break ;;
      *) echo -e "${RED}$(t lang_invalid)${NC}" ;;
    esac
  done
  select_messages
  save_language
  echo -e "${GREEN}✓ $(t lang_saved)${NC}"
  sleep 1
}

# ==============================================================================
# CLI parsing
# ==============================================================================

die() { echo -e "${RED}✗ mktermx:${NC} $(t "$1" "${@:2}")" >&2; exit 1; }

usage() {
  echo -e "${CYAN}$(t help_usage)${NC}"
  echo
  echo -e "$(t help_desc)"
  echo
  echo -e "$(t help_interactive)"
  echo
  echo -e "${YELLOW}$(t help_options)${NC}"
  echo -e "  ${GREEN}$(t help_opt_l)${NC}"
  echo -e "  ${GREEN}$(t help_opt_n)${NC}"
  echo -e "  ${GREEN}$(t help_opt_f)${NC}"
  echo -e "  ${GREEN}$(t help_opt_debug)${NC}"
  echo -e "  ${GREEN}$(t help_opt_h)${NC}"
}

DRY_RUN=0
FORCE=0
DEBUG=0
LANG_OVERRIDE=""

load_saved_language
select_messages
check_message_parity

while [ $# -gt 0 ]; do
  case "$1" in
    -n|--dry-run)     DRY_RUN=1 ;;
    -f|--force)       FORCE=1 ;;
    --debug)          DEBUG=1 ;;
    -l|--lang)
      shift
      LANG_OVERRIDE="${1:-}"
      case "$LANG_OVERRIDE" in
        en|ru) LANG_CODE="$LANG_OVERRIDE"; select_messages; save_language ;;
        *) die bad_lang "$LANG_OVERRIDE" ;;
      esac
      ;;
    --lang=*)
      LANG_OVERRIDE="${1#--lang=}"
      case "$LANG_OVERRIDE" in
        en|ru) LANG_CODE="$LANG_OVERRIDE"; select_messages; save_language ;;
        *) die bad_lang "$LANG_OVERRIDE" ;;
      esac
      ;;
    -h|--help)        usage; exit 0 ;;
    -*)               die bad_option "$1" ;;
    *)                die unexpected_arg "$1" ;;
  esac
  shift
done

[ "$DEBUG" -eq 1 ] && set -x

if [ -z "$LANG_OVERRIDE" ] && [ ! -r "$CONFIG_FILE" ]; then
  interactive_language_menu
fi

print_banner

# ==============================================================================
# Helpers
# ==============================================================================

# read -p does not interpret \033 escapes; print the colored prompt with
# printf, then read with an empty prompt.
read_colored() {
  local __var="$1" __key="$2"
  printf '%s' "$(echo -e "${CYAN}$(t "$__key")${NC}")"
  IFS= read -r "$__var" || eval "$__var=''"
}

# Back up a path before overwriting/removing it. Avoids timestamp collisions
# by appending a counter if the backup name already exists.
backup_path() {
  local path="$1"
  if [ -e "$path" ]; then
    local ts backup n
    ts=$(date +"%Y%m%d_%H%M%S")
    backup="${path}.bak.${ts}"
    n=1
    while [ -e "$backup" ]; do
      backup="${path}.bak.${ts}.${n}"
      n=$((n + 1))
    done
    mv -- "$path" "$backup"
    echo -e "${YELLOW}$(t backup_made "$backup")${NC}"
    return 0
  fi
  return 1
}

# Run a step and report success/failure. Never aborts the whole script
# because of one failing step (network, mirror, package).
# Termux 'pkg update' returns exit code 100 when updates are available —
# treat that as success, not failure.
run_step() {
  local key="$1"; shift
  local rc=0
  "$@" || rc=$?
  if [ "$rc" -eq 0 ] || [ "$rc" -eq 100 ]; then
    echo -e "${GREEN}✓ $(t step_done "$(t "$key")")${NC}"
    return 0
  fi
  echo -e "${YELLOW}$(t step_failed "$(t "$key")")${NC}" >&2
  return 1
}

# ==============================================================================
# Termux guard
# ==============================================================================

if [ "${TERMUX_VERSION:-}" = "" ] && [ ! -d "/data/data/com.termux" ]; then
  if [ "$FORCE" -eq 0 ] && [ -t 0 ]; then
    printf '%s' "$(echo -e "${CYAN}$(t not_termux)${NC}")"
    IFS= read -r go || go=""
    [[ "$go" =~ ^[Yy] ]] || { echo -e "${YELLOW}$(t aborted)${NC}"; exit 0; }
  fi
fi

# ==============================================================================
# Plan
# ==============================================================================

PACKAGES=(
  zsh git wget curl unzip tar
  neovim vim
  build-essential clang lldb cmake ninja
  python nodejs
  ripgrep fd bat eza zoxide fzf
  termux-api
  silversearcher-ag universal-ctags lazygit shellcheck
)

echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📋 $(t plan_title)${NC}"
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}$(t plan_packages)${NC}"
# Print each package on its own line with a bullet.
for pkg in "${PACKAGES[@]}"; do
  printf '  %s- %s%s\n' "$YELLOW" "$pkg" "$NC"
done
echo -e "${CYAN}$(t plan_zsh)${NC}"
echo -e "${CYAN}$(t plan_vim)${NC}"
echo -e "${CYAN}$(t plan_nvim)${NC}"
echo -e "${CYAN}$(t plan_shell)${NC}"
echo

if [ "$DRY_RUN" -eq 1 ]; then
  echo -e "${GREEN}$(t dry_run)${NC}"
  exit 0
fi

if [ "$FORCE" -eq 0 ]; then
  if [ ! -t 0 ]; then
    die no_tty
  fi
  read_colored ans confirm
  ans="${ans:-Y}"
  [[ "$ans" =~ ^[Yy] ]] || { echo -e "${YELLOW}$(t aborted)${NC}"; exit 0; }
fi

# ==============================================================================
# Step 1 — packages
# ==============================================================================

run_step step_update   pkg update -y || true
run_step step_packages pkg install -y "${PACKAGES[@]}" || true

run_step step_python bash -c 'python -m pip install --upgrade pynvim black flake8' || true

if command -v npm >/dev/null 2>&1; then
  run_step step_node npm install -g --no-audit --no-fund pyright bash-language-server || true
else
  echo -e "${YELLOW}$(t step_failed "$(t step_node)")${NC}" >&2
fi

# TUR: install tur-repo first, then yazi. No redundant 'pkg update' (the
# tur-repo package adds the TUR repository; 'pkg install' refreshes the list).
run_step step_tur  bash -c 'pkg install -y tur-repo' || true
run_step step_yazi bash -c 'pkg install -y yazi ffmpegthumbnailer' || true

# ==============================================================================
# Step 2 — Zsh
# ==============================================================================

echo -e "${CYAN}🐚 $(t step_zsh)${NC}"

# Check the curl succeeded before piping to sh.
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  OMZ_INSTALLER=$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh 2>/dev/null || true)
  if [ -n "$OMZ_INSTALLER" ]; then
    sh -c "$OMZ_INSTALLER" "" --unattended || true
  else
    echo -e "${YELLOW}$(t step_failed "$(t step_zsh)")${NC}" >&2
  fi
fi

ZSH_CUSTOM_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
if [ -d "$HOME/.oh-my-zsh" ]; then
  # Guard each clone; a failed clone does not leave a partial dir that
  # future runs treat as "already installed".
  clone_if_missing() {
    local dir="$1" url="$2"
    if [ -d "$dir" ]; then
      return 0
    fi
    if git clone --depth=1 -- "$url" "$dir" 2>/dev/null; then
      return 0
    fi
    rm -rf -- "$dir"
    return 1
  }

  clone_if_missing "$ZSH_CUSTOM_DIR/themes/powerlevel10k" \
    https://github.com/romkatv/powerlevel10k.git || true

  PLUGIN_DIR="$ZSH_CUSTOM_DIR/plugins"
  clone_if_missing "$PLUGIN_DIR/zsh-autosuggestions" \
    https://github.com/zsh-users/zsh-autosuggestions || true
  clone_if_missing "$PLUGIN_DIR/zsh-syntax-highlighting" \
    https://github.com/zsh-users/zsh-syntax-highlighting.git || true
fi

# Back up an existing ~/.zshrc before replacing it.
backup_path "$HOME/.zshrc" || true

cat > "$HOME/.zshrc" <<'EOF'
# Powerlevel10k instant prompt
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export PATH="$HOME/bin:$PATH"
export ZSH="$HOME/.oh-my-zsh"
export ZSH_CUSTOM="${ZSH_CUSTOM:-$ZSH/custom}"
export EDITOR='nvim'
export VISUAL='nvim'
export CMAKE_EXPORT_COMPILE_COMMANDS=1
export BAT_THEME="ansi"

# Choose the p10k theme only if the theme directory is actually present;
# otherwise fall back to the default Oh My Zsh theme.
if [[ -d "$ZSH_CUSTOM/themes/powerlevel10k" ]]; then
  ZSH_THEME="powerlevel10k/powerlevel10k"
else
  ZSH_THEME="robbyrussell"
fi
plugins=(git zsh-autosuggestions zsh-syntax-highlighting)

# Guard the source: if Oh My Zsh install failed (no network), don't spam
# errors on every shell startup.
if [[ -f "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
fi

POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(context dir vcs)
POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(status command_execution_time background_jobs time)
POWERLEVEL9K_TIME_FORMAT='%D{%H:%M:%S}'
POWERLEVEL9K_DISABLE_CONFIGURATION_WIZARD=true

if command -v eza >/dev/null 2>&1; then
    alias ls='eza --icons --group-directories-first'
    alias ll='eza -lh --icons --git'
    alias la='eza -lah --icons --git'
    alias tree='eza --tree --icons'
else
    alias ll='ls -lh'
    alias la='ls -lah'
fi

alias cl='clear'
alias ..='cd ..'
alias ...='cd ../..'
alias ~='cd ~'
alias nv='nvim'
alias v='vim'
alias zconf='v ~/.zshrc'
alias zreload='source ~/.zshrc'
alias gs='git status'
alias ga='git add'
alias gcm='git commit -m'
alias gp='git push'
alias gpl='git pull'
alias lg='lazygit'

if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init zsh)"
    alias cd='z'
    alias zi='z -i'
fi

export FZF_DEFAULT_COMMAND='fd --type f --strip-cwd-prefix --hidden --follow --exclude .git'
export FZF_DEFAULT_OPTS="--height 40% --layout=reverse --border"
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# Guard the yazi wrapper: only define it if yazi is installed.
if command -v yazi >/dev/null 2>&1; then
  function y() {
    local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
    yazi "$@" --cwd-file="$tmp"
    if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
      builtin cd -- "$cwd"
    fi
    rm -f -- "$tmp"
  }
fi

bindkey -v
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
EOF

echo -e "${GREEN}✓ $(t step_done "$(t step_zsh)")${NC}"

# ==============================================================================
# Step 3 — Vim
# ==============================================================================

echo -e "${CYAN}📝 $(t step_vim)${NC}"

# Verify plug.vim actually downloaded.
mkdir -p "$HOME/.vim/autoload"
if curl -fLo "$HOME/.vim/autoload/plug.vim" --create-dirs \
    https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim 2>/dev/null; then
  :
else
  echo -e "${YELLOW}$(t step_failed "$(t step_vim)")${NC}" >&2
fi

# Back up an existing ~/.vimrc before replacing it.
backup_path "$HOME/.vimrc" || true

cat > "$HOME/.vimrc" <<'EOF'
filetype off
call plug#begin('~/.vim/plugged')
" --- UI & Themes ---
Plug 'vim-airline/vim-airline'
Plug 'vim-airline/vim-airline-themes'
Plug 'preservim/nerdtree'
Plug 'ryanoasis/vim-devicons'
Plug 'morhetz/gruvbox'
Plug 'kien/rainbow_parentheses.vim'
Plug 'junegunn/fzf', { 'do': { -> fzf#install() } }
Plug 'junegunn/fzf.vim'
Plug 'jiangmiao/auto-pairs'
Plug 'tpope/vim-commentary'
" --- Git ---
Plug 'tpope/vim-fugitive'
Plug 'airblade/vim-gitgutter'
Plug 'voldikss/vim-floaterm'
" --- Python & Development ---
Plug 'preservim/tagbar'
Plug 'jeetsukumaran/vim-pythonsense'
Plug 'psf/black'
" --- Testing ---
Plug 'vim-test/vim-test'
" --- Linting и LSP ---
Plug 'dense-analysis/ale'
Plug 'neoclide/coc.nvim', { 'branch': 'release' }
" --- Shell & Bash ---
Plug 'WolfgangMehner/bash-support'
Plug 'koalaman/shellcheck'
call plug#end()

let mapleader = " "
set encoding=utf8
set expandtab smarttab tabstop=4 softtabstop=4 shiftwidth=4
set number relativenumber ruler signcolumn=yes
set updatetime=300
set laststatus=2
set scrolloff=5
set ignorecase smartcase hlsearch incsearch

if has("termguicolors")
    set termguicolors
endif
let g:gruvbox_contrast_dark = 'hard'
colorscheme gruvbox
set background=dark

noremap <C-q> :wq<CR>
inoremap <C-q> <Esc>:wq<CR>
nnoremap <leader>t :terminal<CR>
inoremap jk <Esc>
nnoremap <C-s> :w<CR>

let g:coc_global_extensions = ['coc-pyright', 'coc-sh', 'coc-json']
let g:ale_linters = {'python': ['flake8'], 'sh': ['shellcheck']}

nnoremap <leader>e :NERDTreeToggle<CR>
nnoremap <leader>o :TagbarToggle<CR>
nnoremap <leader>ff :Files<CR>
nnoremap <leader>fb :Buffers<CR>
nnoremap <leader>fg :Rg<CR>
EOF

echo -e "${GREEN}✓ $(t step_done "$(t step_vim)")${NC}"

# ==============================================================================
# Step 4 — Neovim
# ==============================================================================

echo -e "${CYAN}💻 $(t step_neovim)${NC}"

NVIM_DIR="$HOME/.config/nvim"

# Back up the entire existing Neovim config before replacing it.
backup_path "$NVIM_DIR" || true

mkdir -p "$NVIM_DIR/lua/core" "$NVIM_DIR/lua/plugins" "$NVIM_DIR/lua/config"

# init.lua requires every config module that is written below.
cat > "$NVIM_DIR/init.lua" <<'EOF'
require("core.options")
require("core.keymaps")
require("plugins.init")
require("config.lsp")
require("config.cmp")
require("config.autopairs")
require("config.formatting")
require("config.cmake")
require("config.treesitter")
EOF

cat > "$NVIM_DIR/lua/core/options.lua" <<'EOF'
local o = vim.opt
o.number = true
o.relativenumber = true
o.termguicolors = true
o.signcolumn = "yes"
o.cursorline = true
o.updatetime = 250
o.timeoutlen = 300
o.tabstop = 4
o.shiftwidth = 4
o.expandtab = true
o.smartindent = true
-- unnamedplus clipboard has no provider on Termux by default and causes
-- hangs/errors on yank. Only enable it when a provider exists.
if vim.fn.has("clipboard") == 1 then
  o.clipboard = "unnamedplus"
end
o.ignorecase = true
o.smartcase = true
EOF

cat > "$NVIM_DIR/lua/core/keymaps.lua" <<'EOF'
vim.g.mapleader = " "
local map = vim.keymap.set

map({ "n", "i", "v" }, "<C-s>", "<cmd>w<CR><Esc>", { desc = "Save File" })
map({ "n", "i", "v" }, "<C-q>", "<cmd>wq<CR>", { desc = "Save and Quit" })
map("i", "jk", "<Esc>", { silent = true })
map("n", "<Esc>", ":nohlsearch<CR>", { silent = true })

map("n", "<leader>h", "<C-w>h", { desc = "Window Left" })
map("n", "<leader>j", "<C-w>j", { desc = "Window Down" })
map("n", "<leader>k", "<C-w>k", { desc = "Window Up" })
map("n", "<leader>l", "<C-w>l", { desc = "Window Right" })

map("n", "<leader>e", "<cmd>NvimTreeToggle<CR>", { desc = "Explorer" })
map("n", "<leader>ff", "<cmd>Telescope find_files<CR>", { desc = "Find Files" })
map("n", "<leader>fg", "<cmd>Telescope live_grep<CR>", { desc = "Live Grep" })
map("n", "<leader>fb", "<cmd>Telescope buffers<CR>", { desc = "Buffers" })
EOF

# Plugin specs wire their configs so plugins actually configure themselves
# when lazy.nvim installs them.
cat > "$NVIM_DIR/lua/plugins/init.lua" <<'EOF'
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git", lazypath })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  { "nvim-lua/plenary.nvim" },
  { "rebelot/kanagawa.nvim", priority = 1000,
    config = function() vim.cmd("colorscheme kanagawa") end },
  { "nvim-tree/nvim-tree.lua", config = true },
  { "nvim-lualine/lualine.nvim", config = true },
  { "nvim-treesitter/nvim-treesitter", build = ":TSUpdate",
    config = function() require("config.treesitter") end },
  { "neovim/nvim-lspconfig",
    config = function() require("config.lsp") end },
  { "hrsh7th/nvim-cmp",
    dependencies = { "hrsh7th/cmp-nvim-lsp", "hrsh7th/cmp-buffer",
                     "hrsh7th/cmp-path", "L3MON4D3/LuaSnip" },
    config = function() require("config.cmp") end },
  { "windwp/nvim-autopairs", event = "InsertEnter",
    config = function() require("config.autopairs") end },
  { "stevearc/conform.nvim", event = { "BufWritePre" },
    config = function() require("config.formatting") end },
  { "stevearc/aerial.nvim", config = true },
  { "Civitasv/cmake-tools.nvim",
    config = function() require("config.cmake") end },
  { "folke/snacks.nvim", version = ">=2.24.0" },
  { "folke/todo-comments.nvim",
    dependencies = { "nvim-lua/plenary.nvim" }, opts = {} },
  { "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" } },
})
EOF

# Guard lspconfig so a missing clangd / lspconfig does not crash Neovim
# startup. Also guard against nvim-cmp not being loaded yet.
cat > "$NVIM_DIR/lua/config/lsp.lua" <<'EOF'
local ok, lspconfig = pcall(require, "lspconfig")
if not ok then return end

local capabilities = vim.lsp.protocol.make_client_capabilities()
local cmp_ok, cmp_nvim_lsp = pcall(require, "cmp_nvim_lsp")
if cmp_ok then
  capabilities = cmp_nvim_lsp.default_capabilities()
end

-- Only configure clangd if the binary is available.
if vim.fn.executable("clangd") == 1 then
  lspconfig.clangd.setup({
    cmd = {
      "clangd",
      "--background-index",
      "--clang-tidy",
      "--header-insertion=iwyu",
      "--completion-style=detailed",
      "--function-arg-placeholders",
      "--fallback-style=llvm",
    },
    capabilities = capabilities,
    on_attach = function(client, bufnr)
      local opts = { buffer = bufnr }
      vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
      vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
      vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
      vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)
      vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts)
    end
  })
end
EOF

cat > "$NVIM_DIR/lua/config/cmp.lua" <<'EOF'
local ok, cmp = pcall(require, "cmp")
if not ok then return end
local sok, luasnip = pcall(require, "luasnip")
cmp.setup({
    snippet = {
      expand = function(args)
        if sok then luasnip.lsp_expand(args.body) end
      end
    },
    mapping = cmp.mapping.preset.insert({
        ["<C-k>"] = cmp.mapping.select_prev_item(),
        ["<C-j>"] = cmp.mapping.select_next_item(),
        ["<C-Space>"] = cmp.mapping.complete(),
        ["<CR>"] = cmp.mapping.confirm({ select = true }),
    }),
    sources = cmp.config.sources({
      { name = "nvim_lsp" }, { name = "luasnip" },
      { name = "buffer" }, { name = "path" }
    })
})
EOF

cat > "$NVIM_DIR/lua/config/autopairs.lua" <<'EOF'
local ok, npairs = pcall(require, "nvim-autopairs")
if not ok then return end
npairs.setup({ check_ts = true })
local cmp_ok, cmp = pcall(require, "cmp")
if cmp_ok then
  local cmp_autopairs = require("nvim-autopairs.completion.cmp")
  cmp.event:on("confirm_done", cmp_autopairs.on_confirm_done())
end
EOF

cat > "$NVIM_DIR/lua/config/formatting.lua" <<'EOF'
local ok, conform = pcall(require, "conform")
if not ok then return end
conform.setup({
  formatters_by_ft = {
    c = { "clang-format" },
    cpp = { "clang-format" },
    cmake = { "cmake_format" },
    lua = { "stylua" },
    python = { "black" },
  },
  format_on_save = { timeout_ms = 500, lsp_fallback = true },
})
EOF

cat > "$NVIM_DIR/lua/config/cmake.lua" <<'EOF'
local ok, cmake = pcall(require, "cmake-tools")
if not ok then return end
cmake.setup({
  cmake_command = "cmake",
  cmake_build_directory = "build/${variant:buildType}",
  cmake_generator = "Ninja",
  cmake_generate_options = { "-DCMAKE_EXPORT_COMPILE_COMMANDS=1" },
  cmake_executor = { name = "quickfix" },
})
EOF

cat > "$NVIM_DIR/lua/config/treesitter.lua" <<'EOF'
local ok, configs = pcall(require, "nvim-treesitter.configs")
if not ok then return end
local iok, install = pcall(require, "nvim-treesitter.install")
if iok then install.compilers = { "clang" } end
configs.setup({
  ensure_installed = { "c", "cpp", "lua", "bash", "python", "cmake", "make", "vim" },
  sync_install = false,
  auto_install = false,
  highlight = { enable = true, additional_vim_regex_highlighting = false },
  indent = { enable = true },
})
EOF

echo -e "${GREEN}✓ $(t step_done "$(t step_neovim)")${NC}"

# ==============================================================================
# Step 5 — default shell
# ==============================================================================

echo -e "${CYAN}🐚 $(t step_shell)${NC}"

# chsh on Termux needs the full path to zsh, and the result must be checked.
if command -v zsh >/dev/null 2>&1; then
  ZSH_PATH="$(command -v zsh)"
  if chsh -s "$ZSH_PATH" 2>/dev/null; then
    echo -e "${GREEN}✓ $(t step_done "$(t step_shell)")${NC}"
  else
    echo -e "${YELLOW}$(t step_failed "$(t step_shell)")${NC}" >&2
  fi
else
  echo -e "${YELLOW}$(t step_failed "$(t step_shell)")${NC}" >&2
fi

# ==============================================================================
# Summary
# ==============================================================================

echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📊 $(t summary_title)${NC}"
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}$(t summary_restart)${NC}"
echo -e "${YELLOW}$(t summary_plug)${NC}"
echo -e "${YELLOW}$(t summary_nvim)${NC}"
echo -e "${YELLOW}$(t summary_p10k)${NC}"
echo
echo -e "${GREEN}✓ $(t done)${NC}"

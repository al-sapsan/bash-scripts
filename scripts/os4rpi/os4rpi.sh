#!/usr/bin/env bash
# ==============================================================================
#
#          FILE: os4rpi.sh
#         USAGE: ./os4rpi.sh
#
#   DESCRIPTION: base setup for a Raspberry Pi 5 lab node (Ubuntu 24.04).
#                See README.md for details.
#
#  REQUIREMENTS: Ubuntu 24.04 on Raspberry Pi 5, sudo, network
#        AUTHOR: Oleg Sokolov (Al'Sapsan)
#        GitHub: https://github.com/al-sapsan
#       CREATED: 2026-10-11 14:23:45
#       VERSION: 2.3
#       UPDATED: 2026-12-30
#       LICENSE: MIT License
#
#      SPDX-License-Identifier: MIT
#      Copyright (c) 2026 Oleg Sokolov (Al'Sapsan)
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'
export DEBIAN_FRONTEND=noninteractive
export APT_LISTCHANGES_FRONTEND=none
export NEEDRESTART_MODE=a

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
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/os4rpi"
CONFIG_FILE="$CONFIG_DIR/lang"

# ==============================================================================
# i18n helpers
# ==============================================================================
declare -A MESSAGES_EN=(
  [banner_title]="OS4RPI — RASPBERRY PI 5 LAB SETUP"
  [banner_sub]="os4rpi — hostname, static IP, SSH, tools, I2C"
  [lang_prompt]="Select interface language:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Invalid choice. Please enter 1 or 2."
  [lang_saved]="Language saved. You can change it later with --lang en|ru."
  [need_non_root]="Do not run as root. The script uses sudo where needed."
  [need_rpi5]="This script targets Raspberry Pi 5 with Ubuntu 24.04 (missing /boot/firmware/config.txt)."
  [plan_title]="Setup plan"
  [plan_hostname]="Hostname: %s"
  [plan_ip]="Static IP: %s (gateway %s)"
  [plan_dns]="DNS: %s, %s"
  [plan_labserv]="Lab server: %s"
  [plan_steps]="Steps to perform:"
  [plan_step_host]="Set hostname"
  [plan_step_ip]="Configure static IP with netplan"
  [plan_step_ssh]="Enable SSH password authentication"
  [plan_step_hosts]="Add lab server to /etc/hosts"
  [plan_step_fan]="Add fan control lines to /boot/firmware/config.txt"
  [plan_step_apt]="Update system and install base packages"
  [plan_step_zsh]="Install Oh My Zsh and plugins"
  [plan_step_tools]="Install fzf, fd, bat, eza, zoxide, yazi"
  [plan_step_shell]="Set default shell to zsh"
  [plan_step_configs]="Fetch configs from lab server (if reachable)"
  [plan_step_i2c]="Enable I2C and install i2c-tools"
  [confirm]="Proceed with setup? [Y/n] "
  [dry_run]="--dry-run: no changes were made."
  [aborted]="❌ Aborted. No changes were made."
  [step_host]="Setting hostname: %s"
  [step_ip]="Configuring static IP: %s"
  [step_iface]="Network interface: %s"
  [step_ssh]="Enabling SSH password authentication..."
  [step_hosts]="Adding lab server to /etc/hosts..."
  [step_fan]="Configuring fan control..."
  [step_fan_done]="Fan lines added to config.txt."
  [step_fan_skip]="Fan already configured."
  [step_apt_update]="Updating system package index..."
  [step_apt_upgrade]="Upgrading system packages..."
  [step_apt_install]="Installing base packages..."
  [step_omz]="Installing Oh My Zsh..."
  [step_omz_fail]="Oh My Zsh install failed (no network?)."
  [step_zsh_plugins]="Installing zsh plugins..."
  [step_tools]="Installing CLI utilities..."
  [step_tools_fail]="Some CLI utilities failed to install: %s"
  [step_yazi]="Installing Yazi..."
  [step_yazi_fail]="Yazi not installed (neither apt nor cargo)."
  [step_shell]="Setting default shell to zsh..."
  [step_shell_fail]="chsh failed for shell %s. Ensure it is listed in /etc/shells, then retry."
  [step_configs]="Fetching configs from lab server..."
  [step_configs_ok]="Configs fetched from lab server."
  [step_configs_fail]="Lab server unreachable — writing a basic .zshrc."
  [step_configs_untrusted]="Warning: downloaded configs are sourced by your shell. Review them before logging in again."
  [step_i2c]="Enabling I2C..."
  [step_done]="🟢 Step complete: %s"
  [step_failed]="⛔️ Step failed: %s"
  [bad_hostname]="Invalid hostname: %s (RFC 1123: letters, digits, dashes; 1-63 chars; no leading/trailing dash)."
  [bad_ip]="Invalid IP address: %s (expected dotted-quad IPv4, optionally with /prefix)."
  [bad_gateway]="Gateway %s is not in the same /24 as %s."
  [netplan_backup]="Backed up existing netplan config to %s"
  [netplan_session_warn]="Static IP will be applied immediately. If you are connected over SSH, your session may drop."
  [summary_title]="Setup complete"
  [summary_hostname]="Hostname: %s"
  [summary_ip]="IP: %s"
  [summary_i2c]="I2C: enabled"
  [summary_temp]="Temperature: %s"
  [summary_next]="Next steps:"
  [summary_reboot]="1. sudo reboot"
  [summary_ros]="2. Install ROS 2 Jazzy (separate script)"
  [summary_i2cdetect]="3. sudo i2cdetect -y 1"
  [done]="✅ Done."
  [bad_option]="unknown option: %s (try --help)"
  [bad_lang]="invalid language: %s (expected 'en' or 'ru')"
  [no_tty]="stdin is not a TTY; run interactively or pass --force"
  [help_usage]="Usage: os4rpi [options] [hostname] [static_ip]"
  [help_desc]="Base setup for a Raspberry Pi 5 lab node running Ubuntu 24.04:\nhostname, static IP, SSH password auth, /etc/hosts entry, fan control,\nbase packages, zsh + Oh My Zsh, CLI tools, optional configs from a lab\nserver, and I2C."
  [help_interactive]="If hostname or IP are not given, defaults are used:\n  hostname: alpha-01, IP: 192.168.0.50"
  [help_options]="Options:"
  [help_opt_l]="-l, --lang en|ru    Interface language: for Russian type '--lang ru'"
  [help_opt_n]="-n, --dry-run       Show the plan; make no changes"
  [help_opt_f]="-f, --force         Skip confirmation prompt"
  [help_opt_debug]="    --debug         Enable 'set -x' for troubleshooting"
  [help_opt_h]="-h, --help          Show this help and exit 0"
)

declare -A MESSAGES_RU=(
  [banner_title]="OS4RPI — НАСТРОЙКА RASPBERRY PI 5"
  [banner_sub]="os4rpi — hostname, статический IP, SSH, утилиты, I2C"
  [lang_prompt]="Выберите язык интерфейса:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Неверный выбор. Введите 1 или 2."
  [lang_saved]="Язык сохранён. Изменить можно флагом --lang en|ru."
  [need_non_root]="Не запускайте от root. Скрипт использует sudo где нужно."
  [need_rpi5]="Скрипт рассчитан на Raspberry Pi 5 с Ubuntu 24.04 (нет /boot/firmware/config.txt)."
  [plan_title]="План настройки"
  [plan_hostname]="Hostname: %s"
  [plan_ip]="Статический IP: %s (шлюз %s)"
  [plan_dns]="DNS: %s, %s"
  [plan_labserv]="Lab-сервер: %s"
  [plan_steps]="Шаги:"
  [plan_step_host]="Установить hostname"
  [plan_step_ip]="Настроить статический IP через netplan"
  [plan_step_ssh]="Включить SSH-аутентификацию по паролю"
  [plan_step_hosts]="Добавить lab-сервер в /etc/hosts"
  [plan_step_fan]="Добавить строки управления вентилятором в /boot/firmware/config.txt"
  [plan_step_apt]="Обновить систему и установить базовые пакеты"
  [plan_step_zsh]="Установить Oh My Zsh и плагины"
  [plan_step_tools]="Установить fzf, fd, bat, eza, zoxide, yazi"
  [plan_step_shell]="Сделать zsh оболочкой по умолчанию"
  [plan_step_configs]="Загрузить конфиги с lab-сервера (если доступен)"
  [plan_step_i2c]="Включить I2C и установить i2c-tools"
  [confirm]="Начать настройку? [Y/n] "
  [dry_run]="--dry-run: изменения не вносились."
  [aborted]="❌ Отменено. Изменения не вносились."
  [step_host]="Установка hostname: %s"
  [step_ip]="Настройка статического IP: %s"
  [step_iface]="Сетевой интерфейс: %s"
  [step_ssh]="Включение SSH-аутентификации по паролю..."
  [step_hosts]="Добавление lab-сервера в /etc/hosts..."
  [step_fan]="Настройка вентилятора..."
  [step_fan_done]="Строки вентилятора добавлены в config.txt."
  [step_fan_skip]="Вентилятор уже настроен."
  [step_apt_update]="Обновление индекса пакетов..."
  [step_apt_upgrade]="Обновление пакетов системы..."
  [step_apt_install]="Установка базовых пакетов..."
  [step_omz]="Установка Oh My Zsh..."
  [step_omz_fail]="Установка Oh My Zsh не удалась (нет сети?)."
  [step_zsh_plugins]="Установка плагинов zsh..."
  [step_tools]="Установка CLI-утилит..."
  [step_tools_fail]="Некоторые CLI-утилиты не установлены: %s"
  [step_yazi]="Установка Yazi..."
  [step_yazi_fail]="Yazi не установлен (ни apt, ни cargo)."
  [step_shell]="Смена оболочки по умолчанию на zsh..."
  [step_shell_fail]="chsh не удался для оболочки %s. Убедитесь, что она есть в /etc/shells, затем повторите."
  [step_configs]="Загрузка конфигов с lab-сервера..."
  [step_configs_ok]="Конфиги загружены с lab-сервера."
  [step_configs_fail]="Lab-сервер недоступен — записываю базовый .zshrc."
  [step_configs_untrusted]="Внимание: загруженные конфиги исполняются вашей оболочкой. Проверьте их перед следующим входом."
  [step_i2c]="Включение I2C..."
  [step_done]="🟢 Шаг выполнен: %s"
  [step_failed]="⛔️ Шаг не удался: %s"
  [bad_hostname]="Неверный hostname: %s (RFC 1123: буквы, цифры, дефисы; 1-63 символа; без дефиса в начале/конце)."
  [bad_ip]="Неверный IP-адрес: %s (ожидается IPv4 в точечной нотации, опционально с /prefix)."
  [bad_gateway]="Шлюз %s не в той же /24, что и %s."
  [netplan_backup]="Существующий netplan-конфиг сохранён в %s"
  [netplan_session_warn]="Статический IP будет применён немедленно. При подключении по SSH сессия может оборваться."
  [summary_title]="Настройка завершена"
  [summary_hostname]="Hostname: %s"
  [summary_ip]="IP: %s"
  [summary_i2c]="I2C: включён"
  [summary_temp]="Температура: %s"
  [summary_next]="Следующие шаги:"
  [summary_reboot]="1. sudo reboot"
  [summary_ros]="2. Установка ROS 2 Jazzy (отдельный скрипт)"
  [summary_i2cdetect]="3. sudo i2cdetect -y 1"
  [done]="✅ Готово."
  [bad_option]="неизвестная опция: %s (см. --help)"
  [bad_lang]="неверный язык: %s (ожидается 'en' или 'ru')"
  [no_tty]="stdin не является TTY; запускайте интерактивно или передайте --force"
  [help_usage]="Использование: os4rpi [опции] [hostname] [static_ip]"
  [help_desc]="Базовая настройка узла Raspberry Pi 5 под Ubuntu 24.04:\nhostname, статический IP, SSH по паролю, запись в /etc/hosts, вентилятор,\nбазовые пакеты, zsh + Oh My Zsh, CLI-утилиты, опциональная загрузка\nконфигов с lab-сервера и I2C."
  [help_interactive]="Если hostname или IP не заданы, используются значения по умолчанию:\n  hostname: alpha-01, IP: 192.168.0.50"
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

die() { echo -e "${RED}✗ os4rpi:${NC} $(t "$1" "${@:2}")" >&2; exit 1; }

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
ARG_HOSTNAME=""
ARG_STATIC_IP=""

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
    --)               shift; while [ $# -gt 0 ]; do
                        if [ -z "$ARG_HOSTNAME" ]; then ARG_HOSTNAME="$1"; else ARG_STATIC_IP="$1"; fi
                        shift
                      done; break ;;
    -*)               die bad_option "$1" ;;
    *)
      if [ -z "$ARG_HOSTNAME" ]; then ARG_HOSTNAME="$1"; else ARG_STATIC_IP="$1"; fi
      ;;
  esac
  shift
done

[ "$DEBUG" -eq 1 ] && set -x

if [ -z "$LANG_OVERRIDE" ] && [ ! -r "$CONFIG_FILE" ]; then
  interactive_language_menu
fi

print_banner

# ==============================================================================
# Configuration + validation
# ==============================================================================

HOSTNAME_VALUE="${ARG_HOSTNAME:-alpha-01}"
STATIC_IP_VALUE="${ARG_STATIC_IP:-192.168.0.50}"

# Allow optional /prefix in STATIC_IP_VALUE; default /24.
if [[ "$STATIC_IP_VALUE" == */* ]]; then
  STATIC_IP_ADDR="${STATIC_IP_VALUE%%/*}"
  STATIC_IP_PREFIX="${STATIC_IP_VALUE#*/}"
else
  STATIC_IP_ADDR="$STATIC_IP_VALUE"
  STATIC_IP_PREFIX="24"
fi

validate_hostname() {
  local h="$1"
  [ "${#h}" -ge 1 ] && [ "${#h}" -le 63 ] || return 1
  [[ "$h" =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?$ ]] || return 1
  return 0
}

validate_ipv4() {
  local ip="$1" o1 o2 o3 o4 o
  [[ "$ip" =~ ^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})$ ]] || return 1
  o1="${BASH_REMATCH[1]}"; o2="${BASH_REMATCH[2]}"
  o3="${BASH_REMATCH[3]}"; o4="${BASH_REMATCH[4]}"
  for o in "$o1" "$o2" "$o3" "$o4"; do
    local n="${o#"${o%%[!0]*}"}"
    [ -z "$n" ] && n="0"
    [ "$n" -ge 0 ] && [ "$n" -le 255 ] || return 1
  done
  return 0
}

validate_prefix() {
  local p="$1"
  [[ "$p" =~ ^[0-9]+$ ]] || return 1
  local n="${p#"${p%%[!0]*}"}"
  [ -z "$n" ] && n="0"
  [ "$n" -ge 1 ] && [ "$n" -le 32 ] || return 1
  return 0
}

if ! validate_hostname "$HOSTNAME_VALUE"; then
  die bad_hostname "$HOSTNAME_VALUE"
fi
if ! validate_ipv4 "$STATIC_IP_ADDR"; then
  die bad_ip "$STATIC_IP_VALUE"
fi
if ! validate_prefix "$STATIC_IP_PREFIX"; then
  die bad_ip "$STATIC_IP_VALUE"
fi

# Derive the gateway from the first three octets of the static IP.
IFS='.' read -r IP_O1 IP_O2 IP_O3 IP_O4 <<< "$STATIC_IP_ADDR"
GATEWAY="${IP_O1}.${IP_O2}.${IP_O3}.1"

# Derive the lab server from the same /24.
LAB_SERV="${IP_O1}.${IP_O2}.${IP_O3}.10"

# Sanity check that the gateway is in the same /24 (only meaningful for /24).
if [ "$STATIC_IP_PREFIX" = "24" ]; then
  if [ "${IP_O1}.${IP_O2}.${IP_O3}" != "$(printf '%s' "$GATEWAY" | awk -F. '{print $1"."$2"."$3}')" ]; then
    die bad_gateway "$GATEWAY" "$STATIC_IP_ADDR"
  fi
fi

DNS1="1.1.1.1"
DNS2="1.0.0.1"

# ==============================================================================
# Checks
# ==============================================================================

if [ "$(id -u)" -eq 0 ]; then
  die need_non_root
fi

if [ ! -f /boot/firmware/config.txt ]; then
  die need_rpi5
fi

# ==============================================================================
# Helpers
# ==============================================================================

# read -p does not interpret \033 escapes.
read_colored() {
  local __var="$1" __key="$2"
  printf '%s' "$(echo -e "${CYAN}$(t "$__key")${NC}")"
  IFS= read -r "$__var" || eval "$__var=''"
}

# Append lines to a file safely. Uses 'tee -a' (not 'sed -i') so the FAT32
# boot partition is not rewritten in place, and ensures a newline before the
# appended block.
append_lines() {
  local file="$1"; shift
  if [ -s "$file" ]; then
    local last
    last=$(tail -c 1 -- "$file" 2>/dev/null || true)
    if [ -n "$last" ]; then
      printf '\n' | sudo tee -a -- "$file" >/dev/null
    fi
  fi
  local line
  for line in "$@"; do
    printf '%s\n' "$line" | sudo tee -a -- "$file" >/dev/null
  done
}

# Pick the interface that has the default route, not the first UP one.
detect_iface() {
  local iface=""
  if command -v ip >/dev/null 2>&1; then
    iface=$(ip route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="dev"){print $(i+1); exit}}')
  fi
  if [ -z "$iface" ]; then
    iface=$(ip -br a 2>/dev/null | awk '$2=="UP" && $1!="lo" {print $1; exit}')
  fi
  if [ -z "$iface" ]; then
    iface="eth0"
  fi
  printf '%s' "$iface"
}

# Run a step and report success/failure; failures don't abort the whole
# script (network, mirror, optional tools).
run_step() {
  local key="$1"; shift
  if "$@"; then
    echo -e "${GREEN}✓ $(t step_done "$(t "$key")")${NC}"
    return 0
  else
    echo -e "${YELLOW}$(t step_failed "$(t "$key")")${NC}" >&2
    return 1
  fi
}

# Write a minimal .zshrc when the lab server is unreachable. Uses C.UTF-8
# (always available on minimal Ubuntu) and guards the Oh My Zsh source so a
# failed Oh My Zsh install doesn't spam errors on every shell startup.
write_basic_zshrc() {
  cat > "$HOME/.zshrc" <<'ZSHEOF'
export LANG=C.UTF-8
export LC_ALL=C.UTF-8
export PATH="$HOME/.local/bin:$HOME/bin:/usr/local/bin:/usr/local/sbin:$PATH"
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git docker systemd ssh history command-not-found)
if [ -f "$ZSH/oh-my-zsh.sh" ]; then
  source "$ZSH/oh-my-zsh.sh"
fi
source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh 2>/dev/null
source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh 2>/dev/null
alias ls='eza --icons --group-directories-first --color=always'
alias ll='eza -la --icons --group-directories-first --header --color=always'
alias vi='nvim'
alias vim='nvim'
ZSHEOF
}

# ==============================================================================
# Plan
# ==============================================================================

echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📋 $(t plan_title)${NC}"
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}$(t plan_hostname "$HOSTNAME_VALUE")${NC}"
echo -e "${CYAN}$(t plan_ip "${STATIC_IP_ADDR}/${STATIC_IP_PREFIX}" "$GATEWAY")${NC}"
echo -e "${CYAN}$(t plan_dns "$DNS1" "$DNS2")${NC}"
echo -e "${CYAN}$(t plan_labserv "$LAB_SERV")${NC}"
echo -e "${CYAN}$(t plan_steps)${NC}"
echo -e "  ${GREEN}1${NC}) $(t plan_step_host)"
echo -e "  ${GREEN}2${NC}) $(t plan_step_ip)"
echo -e "  ${GREEN}3${NC}) $(t plan_step_ssh)"
echo -e "  ${GREEN}4${NC}) $(t plan_step_hosts)"
echo -e "  ${GREEN}5${NC}) $(t plan_step_fan)"
echo -e "  ${GREEN}6${NC}) $(t plan_step_apt)"
echo -e "  ${GREEN}7${NC}) $(t plan_step_zsh)"
echo -e "  ${GREEN}8${NC}) $(t plan_step_tools)"
echo -e "  ${GREEN}9${NC}) $(t plan_step_shell)"
echo -e "  ${GREEN}10${NC}) $(t plan_step_configs)"
echo -e "  ${GREEN}11${NC}) $(t plan_step_i2c)"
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
# 1. Hostname
# ==============================================================================

echo -e "${CYAN}🏷️  $(t step_host "$HOSTNAME_VALUE")${NC}"
if run_step step_host sudo hostnamectl set-hostname "$HOSTNAME_VALUE"; then
  # Remove any stale '127.0.1.1 <old-name>' entry, then add the new one.
  if [ -f /etc/hosts ]; then
    if grep -qE '^[[:space:]]*127\.0\.1\.1[[:space:]]+' /etc/hosts; then
      # Delete existing 127.0.1.1 lines (we add the correct one below).
      sudo sed -i '/^[[:space:]]*127\.0\.1\.1[[:space:]]/d' /etc/hosts 2>/dev/null || true
    fi
  fi
  # Update /etc/hosts so 'sudo' and friends don't warn.
  append_lines /etc/hosts "127.0.1.1 $HOSTNAME_VALUE"
fi

# ==============================================================================
# 2. Static IP
# ==============================================================================

echo -e "${CYAN}🌐 $(t step_ip "${STATIC_IP_ADDR}/${STATIC_IP_PREFIX}")${NC}"
IFACE="$(detect_iface)"
echo -e "${CYAN}$(t step_iface "$IFACE")${NC}"

# Warn the user that applying the static IP will drop an SSH session.
if [ -n "${SSH_CONNECTION:-}" ]; then
  echo -e "${YELLOW}$(t netplan_session_warn)${NC}" >&2
fi

# Write a dedicated netplan file and back up the cloud-init one, so
# cloud-init regeneration on next boot doesn't undo the config.
NETPLAN_FILE="/etc/netplan/99-os4rpi.yaml"
if [ -f /etc/netplan/50-cloud-init.yaml ] && [ ! -f /etc/netplan/50-cloud-init.yaml.bak ]; then
  sudo cp -a -- /etc/netplan/50-cloud-init.yaml /etc/netplan/50-cloud-init.yaml.bak
  echo -e "${YELLOW}$(t netplan_backup "/etc/netplan/50-cloud-init.yaml.bak")${NC}"
fi

sudo tee "$NETPLAN_FILE" >/dev/null <<EOF
network:
  version: 2
  ethernets:
    $IFACE:
      dhcp4: no
      addresses:
        - $STATIC_IP_ADDR/$STATIC_IP_PREFIX
      routes:
        - to: default
          via: $GATEWAY
      nameservers:
        addresses:
          - $DNS1
          - $DNS2
EOF
# Restrict permissions — netplan warns on world-readable config files.
sudo chmod 600 "$NETPLAN_FILE"

# Validate YAML before applying; if invalid, keep the old config.
if sudo netplan generate 2>/dev/null; then
  run_step step_ip sudo netplan apply || true
else
  echo -e "${RED}$(t step_failed "$(t step_ip "${STATIC_IP_ADDR}/${STATIC_IP_PREFIX}")")${NC}" >&2
fi

# ==============================================================================
# 3. SSH password auth
# ==============================================================================

echo -e "${CYAN}🔑 $(t step_ssh)${NC}"
if [ -f /etc/ssh/sshd_config.d/50-cloud-init.conf ]; then
  sudo sed -i 's/^[[:space:]]*PasswordAuthentication[[:space:]]\+no/PasswordAuthentication yes/' \
    /etc/ssh/sshd_config.d/50-cloud-init.conf 2>/dev/null || true
else
  echo "PasswordAuthentication yes" | sudo tee /etc/ssh/sshd_config.d/99-lab4ros.conf >/dev/null
fi
run_step step_ssh sudo systemctl restart ssh || true

# ==============================================================================
# 4. /etc/hosts
# ==============================================================================

echo -e "${CYAN}📝 $(t step_hosts)${NC}"
# Use fixed-string grep so dots in the IP are not treated as regex.
if ! grep -qF -- "$LAB_SERV" /etc/hosts; then
  append_lines /etc/hosts "$LAB_SERV lab-serv"
fi
echo -e "${GREEN}✓ $(t step_done "$(t step_hosts)")${NC}"

# ==============================================================================
# 5. Fan control
# ==============================================================================

echo -e "${CYAN}🌀 $(t step_fan)${NC}"
FAN_LINES=(
  "dtparam=fan_temp0=50000,fan_temp0_hyst=5000,fan_temp0_speed=75"
  "dtparam=fan_temp1=60000,fan_temp1_hyst=5000,fan_temp1_speed=125"
  "dtparam=fan_temp2=67000,fan_temp2_hyst=5000,fan_temp2_speed=175"
  "dtparam=fan_temp3=70000,fan_temp3_hyst=5000,fan_temp3_speed=255"
)

# Append with 'tee -a' instead of 'sed -i' (which breaks on multi-line
# strings and rewrites FAT32 in place).
if ! grep -q "fan_temp0" /boot/firmware/config.txt; then
  if grep -q '^\[all\]' /boot/firmware/config.txt; then
    append_lines /boot/firmware/config.txt "${FAN_LINES[@]}"
    echo -e "${GREEN}✓ $(t step_fan_done)${NC}"
  else
    append_lines /boot/firmware/config.txt "[all]" "${FAN_LINES[@]}"
    echo -e "${GREEN}✓ $(t step_fan_done)${NC}"
  fi
else
  echo -e "${GREEN}✓ $(t step_fan_skip)${NC}"
fi

# ==============================================================================
# 6. Base packages
# ==============================================================================

echo -e "${CYAN}📦 $(t step_apt_update)${NC}"
run_step step_apt_update  sudo apt-get update  -qq || true
run_step step_apt_upgrade sudo apt-get upgrade -y -qq || true

echo -e "${CYAN}📦 $(t step_apt_install)${NC}"
run_step step_apt_install sudo apt-get install -y -qq \
  zsh tmux htop ncdu jq neovim curl wget git ca-certificates || true

# ==============================================================================
# 7. Oh My Zsh + plugins
# ==============================================================================

echo -e "${CYAN}🐚 $(t step_omz)${NC}"
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  # Check the curl succeeded before piping to sh.
  OMZ_INSTALLER=$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh 2>/dev/null || true)
  if [ -n "$OMZ_INSTALLER" ]; then
    if sh -c "$OMZ_INSTALLER" "" --unattended; then
      echo -e "${GREEN}✓ $(t step_done "$(t step_omz)")${NC}"
    else
      echo -e "${YELLOW}$(t step_omz_fail)${NC}" >&2
    fi
  else
    echo -e "${YELLOW}$(t step_omz_fail)${NC}" >&2
  fi
else
  echo -e "${GREEN}✓ $(t step_done "$(t step_omz)")${NC}"
fi

echo -e "${CYAN}🐚 $(t step_zsh_plugins)${NC}"
# Try apt first, then git clone into $ZSH_CUSTOM/plugins if apt fails.
PLUGINS_OK=1
if ! sudo apt-get install -y -qq zsh-autosuggestions zsh-syntax-highlighting 2>/dev/null; then
  PLUGINS_OK=0
fi
if [ "$PLUGINS_OK" -eq 0 ] && [ -d "$HOME/.oh-my-zsh/custom/plugins" ]; then
  ZSH_CUSTOM_PLUGINS="$HOME/.oh-my-zsh/custom/plugins"
  if [ ! -d "$ZSH_CUSTOM_PLUGINS/zsh-autosuggestions" ]; then
    git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions \
      "$ZSH_CUSTOM_PLUGINS/zsh-autosuggestions" 2>/dev/null || true
  fi
  if [ ! -d "$ZSH_CUSTOM_PLUGINS/zsh-syntax-highlighting" ]; then
    git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting \
      "$ZSH_CUSTOM_PLUGINS/zsh-syntax-highlighting" 2>/dev/null || true
  fi
fi
echo -e "${GREEN}✓ $(t step_done "$(t step_zsh_plugins)")${NC}"

# ==============================================================================
# 8. CLI utilities
# ==============================================================================

echo -e "${CYAN}🛠️  $(t step_tools)${NC}"

MISSING_TOOLS=()
install_one_tool() {
  local pkg="$1"
  if ! sudo apt-get install -y -qq "$pkg" 2>/dev/null; then
    MISSING_TOOLS+=("$pkg")
  fi
}

for pkg in fzf fd-find bat eza zoxide; do
  install_one_tool "$pkg"
done

mkdir -p "$HOME/.local/bin"
# Guard the symlinks: don't overwrite an existing binary/symlink.
if [ -x /usr/bin/batcat ] && [ ! -e "$HOME/.local/bin/bat" ]; then
  ln -sf /usr/bin/batcat "$HOME/.local/bin/bat"
fi
if [ -x /usr/bin/fdfind ] && [ ! -e "$HOME/.local/bin/fd" ]; then
  ln -sf /usr/bin/fdfind "$HOME/.local/bin/fd"
fi

if [ "${#MISSING_TOOLS[@]}" -gt 0 ]; then
  # Join with spaces regardless of IFS (which contains \n here).
  MISSING_LIST=$(printf '%s ' "${MISSING_TOOLS[@]}")
  echo -e "${YELLOW}$(t step_tools_fail "${MISSING_LIST% }")${NC}" >&2
else
  echo -e "${GREEN}✓ $(t step_done "$(t step_tools)")${NC}"
fi

echo -e "${CYAN}🛠️  $(t step_yazi)${NC}"
if ! command -v yazi >/dev/null 2>&1; then
  # yazi is not a snap. Try apt (universe), then cargo.
  if sudo apt-get install -y -qq yazi 2>/dev/null; then
    echo -e "${GREEN}✓ $(t step_done "$(t step_yazi)")${NC}"
  elif command -v cargo >/dev/null 2>&1; then
    if cargo install --locked yazi-fm yazi-cli 2>/dev/null; then
      echo -e "${GREEN}✓ $(t step_done "$(t step_yazi)")${NC}"
    else
      echo -e "${YELLOW}$(t step_yazi_fail)${NC}" >&2
    fi
  else
    echo -e "${YELLOW}$(t step_yazi_fail)${NC}" >&2
  fi
else
  echo -e "${GREEN}✓ $(t step_done "$(t step_yazi)")${NC}"
fi

# ==============================================================================
# 9. Default shell
# ==============================================================================

echo -e "${CYAN}🐚 $(t step_shell)${NC}"
TARGET_USER="$(id -un)"
ZSH_BIN="$(command -v zsh || true)"
if [ -n "$ZSH_BIN" ]; then
  if sudo chsh -s "$ZSH_BIN" "$TARGET_USER" 2>/dev/null; then
    echo -e "${GREEN}✓ $(t step_done "$(t step_shell)")${NC}"
  else
    echo -e "${YELLOW}$(t step_shell_fail "$ZSH_BIN")${NC}" >&2
  fi
else
  # zsh isn't installed; pass a placeholder so the message still makes sense.
  echo -e "${YELLOW}$(t step_shell_fail "zsh")${NC}" >&2
fi

# ==============================================================================
# 10. Configs from lab server
# ==============================================================================

echo -e "${CYAN}📥 $(t step_configs)${NC}"
SCP_OPTS=(-o ConnectTimeout=5 -o BatchMode=yes -o StrictHostKeyChecking=accept-new)
if ping -c 1 -W 2 "$LAB_SERV" >/dev/null 2>&1; then
  # Use '~' (unquoted) so scp expands the remote user's home, not the local one.
  if scp "${SCP_OPTS[@]}" "rosdev@$LAB_SERV:/opt/lab-infra/templates/rpi/.zshrc" "$HOME/.zshrc" 2>/dev/null; then
    scp "${SCP_OPTS[@]}" "rosdev@$LAB_SERV:~/.tmux.conf" "$HOME/" 2>/dev/null || true
    scp "${SCP_OPTS[@]}" "rosdev@$LAB_SERV:~/.vimrc" "$HOME/" 2>/dev/null || true
    echo -e "${GREEN}✓ $(t step_configs_ok)${NC}"
    echo -e "${YELLOW}$(t step_configs_untrusted)${NC}" >&2
  else
    echo -e "${YELLOW}$(t step_configs_fail)${NC}"
    write_basic_zshrc
  fi
else
  echo -e "${YELLOW}$(t step_configs_fail)${NC}"
  write_basic_zshrc
fi

# ==============================================================================
# 11. I2C
# ==============================================================================

echo -e "${CYAN}🔌 $(t step_i2c)${NC}"
if ! grep -q "dtparam=i2c_arm=on" /boot/firmware/config.txt; then
  append_lines /boot/firmware/config.txt "dtparam=i2c_arm=on"
fi
run_step step_i2c sudo apt-get install -y -qq i2c-tools python3-smbus || true

# ==============================================================================
# Summary
# ==============================================================================

TEMP="N/A"
if [ -r /sys/class/thermal/thermal_zone0/temp ]; then
  RAW_TEMP=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || true)
  if [[ "$RAW_TEMP" =~ ^[0-9]+$ ]]; then
    TEMP=$(awk -v t="$RAW_TEMP" 'BEGIN{printf "%.1f C", t/1000}')
  fi
fi

CURRENT_IP="$(hostname -I 2>/dev/null | awk '{print $1}')"
[ -n "$CURRENT_IP" ] || CURRENT_IP="(unknown)"

echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📊 $(t summary_title)${NC}"
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}$(t summary_hostname "$(hostname)")${NC}"
echo -e "${CYAN}$(t summary_ip "$CURRENT_IP")${NC}"
echo -e "${CYAN}$(t summary_i2c)${NC}"
echo -e "${CYAN}$(t summary_temp "$TEMP")${NC}"
echo
echo -e "${YELLOW}$(t summary_next)${NC}"
echo -e "${YELLOW}$(t summary_reboot)${NC}"
echo -e "${YELLOW}$(t summary_ros)${NC}"
echo -e "${YELLOW}$(t summary_i2cdetect)${NC}"
echo
echo -e "${GREEN}✓ $(t done)${NC}"

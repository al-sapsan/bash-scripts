#!/usr/bin/env bash
# ==============================================================================
#
#          FILE: pack2rm.sh
#         USAGE: ./pack2rm.sh
#
#   DESCRIPTION: remove ROS 2 packages from a colcon workspace safely.
#                See README.md for details.
#
#  REQUIREMENTS: ROS2, colcon (optional for --rebuild), dpkg-query (for APT)
#        AUTHOR: Oleg Sokolov (Al`Sapsan)
#        GitHub: https://github.com/al-sapsan
#       CREATED: 2026-12-26 15:22:20
#       VERSION: 1.5
#       UPDATED: 2026-12-30
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'
export LC_ALL=C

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
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/pack2rm"
CONFIG_FILE="$CONFIG_DIR/lang"

# ==============================================================================
# i18n helpers
# ==============================================================================
declare -A MESSAGES_EN=(
  [banner_title]="ROS 2 WORKSPACE PACKAGE REMOVER"
  [banner_sub]="pack2rm — safe removal of colcon workspace packages"
  [lang_prompt]="Select interface language:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Invalid choice. Please enter 1 or 2."
  [lang_saved]="Language saved. You can change it later with --lang en|ru."
  [ws_not_found]="The target directory not found: %s/src"
  [ws_warn_missing]="Warning: %s not found; nothing to clean there."
  [no_packages]="No packages (package.xml) found under %s/src"
  [no_match]="No packages matched."
  [aborted]="❎ Aborted. No changes made."
  [cancelled]="❌ Cancelled."
  [nothing_selected]="Nothing selected."
  [menu_workspace]="Workspace: %s"
  [menu_packages]="Packages (%d):"
  [menu_hint_pick]="Pick a package by number, then choose DONE when finished."
  [menu_hint_all]="Type the number next to ALL to select every package, or QUIT to cancel."
  [menu_all]="--- ALL ---"
  [menu_done]="--- DONE ---"
  [menu_quit]="--- QUIT ---"
  [menu_prompt]="Select> "
  [menu_added]="  + %s (total: %d)"
  [menu_dup]="  (already selected: %s)"
  [plan_workspace]="Workspace: %s"
  [plan_selected]="Packages selected:"
  [plan_dirs]="Workspace directories to delete:"
  [plan_apt]="System (APT) packages to remove:"
  [dry_run]="--dry-run: no changes made."
  [confirm]="Proceed and delete? [Y/n] "
  [removed]="removed %s"
  [removed_indent]="  removed %s"
  [apt_removing]="Removing system packages with apt..."
  [sudo_prompt]="sudo will prompt for a password..."
  [rebuild]="Rebuilding workspace with colcon..."
  [rebuilt]="Workspace rebuilt. Run in your shell:"
  [rebuild_failed]="colcon build failed. See output above."
  [colcon_missing]="colcon not found; skipping rebuild."
  [no_refresh]="Note: environment not refreshed. Run 'colcon build' or re-source install/setup.bash."
  [done]="✅ Done."
  [bad_option]="unknown option: %s (try --help)"
  [bad_pattern]="invalid regular expression: %s (skipping)"
  [bad_lang]="invalid language: %s (expected 'en' or 'ru')"
  [no_tty]="interactive selection requires a TTY; pass patterns explicitly"
  [pkg_name_parse_fail]="Warning: could not parse a valid <name> from %s; falling back to directory basename."
  [pkg_dup_basename]="Warning: duplicate package name '%s' (also declared in %s); ignoring %s."
  [pkg_name_mismatch]="Note: package %s is in %s (directory basename differs)."
  [warn_all_selected]="⚠ All %d package(s) in the workspace are selected."
  [help_usage]="Usage: pack2rm [options] [pattern1 pattern2 ...]"
  [help_desc]="Removes matching ROS2 packages from the current workspace src/ and their\nworkspace artifacts (build/install/log), without touching unrelated packages.\nPatterns are regular expressions matched against full package names."
  [help_run]="The script must be run from the ROS 2 workspace root (the directory that\ncontains src/, build/, install/, log/), or with ROS2_WS set to that root."
  [help_interactive]="If no patterns are given, an interactive selector is shown. Requires a TTY."
  [help_options]="Options:"
  [help_opt_i]="-i, --interactive   Force interactive selector even if patterns are given"
  [help_opt_n]="-n, --dry-run       Show what would be removed; make no changes"
  [help_opt_l]="-l, --list          List workspace packages and exit"
  [help_opt_r]="-r, --rebuild       Rebuild the workspace after removal"
  [help_opt_f]="-f, --force         Skip confirmation prompt"
  [help_opt_apt]="    --no-apt        Do not touch system (APT) packages"
  [help_opt_lang]="    --lang en|ru    Interface language: for Russian type '--lang ru'"
  [help_opt_debug]="    --debug         Enable 'set -x' for troubleshooting"
  [help_opt_h]="-h, --help          Show this help and exit 0"
  [help_keys_title]="Interactive selector keys:"
  [help_keys_1]="  Type the number shown next to a package to toggle it; repeat for more."
  [help_keys_2]="  Type the number next to ALL to select every package."
  [help_keys_3]="  Type the number next to DONE to confirm the current selection."
  [help_keys_4]="  Type the number next to QUIT to cancel and exit."
  [lang_ru_name]="Russian"
  [lang_en_name]="English"
  [list_header]="Packages in %s:"
)

declare -A MESSAGES_RU=(
  [banner_title]="УДАЛЕНИЕ ПАКЕТОВ ROS 2 ИЗ РАБОЧЕГО ПРОСТРАНСТВА"
  [banner_sub]="pack2rm — безопасное удаление пакетов colcon"
  [lang_prompt]="Выберите язык интерфейса:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Неверный выбор. Введите 1 или 2."
  [lang_saved]="Язык сохранён. Изменить можно флагом --lang en|ru."
  [ws_not_found]="Целевой каталог не найден: %s/src"
  [ws_warn_missing]="Предупреждение: %s не найден; чистить нечего."
  [no_packages]="Пакеты (package.xml) не найдены в %s/src"
  [no_match]="Совпадений нет."
  [aborted]="❎ Отменено. Изменений нет."
  [cancelled]="❌ Отменено."
  [nothing_selected]="Ничего не выбрано."
  [menu_workspace]="Рабочее пространство: %s"
  [menu_packages]="Пакеты (%d):"
  [menu_hint_pick]="Выберите пакет по номеру, затем DONE для завершения."
  [menu_hint_all]="Введите номер рядом с ALL, чтобы выбрать все, или QUIT для отмены."
  [menu_all]="--- ALL ---"
  [menu_done]="--- DONE ---"
  [menu_quit]="--- QUIT ---"
  [menu_prompt]="Выбор> "
  [menu_added]="  + %s (всего: %d)"
  [menu_dup]="  (уже выбран: %s)"
  [plan_workspace]="Рабочее пространство: %s"
  [plan_selected]="Выбранные пакеты:"
  [plan_dirs]="Каталоги для удаления:"
  [plan_apt]="Системные (APT) пакеты для удаления:"
  [dry_run]="--dry-run: изменения не вносились."
  [confirm]="Удалить? [Y/n] "
  [removed]="удалён %s"
  [removed_indent]="  удалён %s"
  [apt_removing]="Удаление системных пакетов через apt..."
  [sudo_prompt]="sudo запросит пароль..."
  [rebuild]="Пересборка рабочего пространства через colcon..."
  [rebuilt]="Рабочее пространство пересобрано. Выполните в оболочке:"
  [rebuild_failed]="colcon build не удался. См. вывод выше."
  [colcon_missing]="colcon не найден; пересборка пропущена."
  [no_refresh]="Примечание: окружение не обновлено. Выполните 'colcon build' или переисточьте install/setup.bash."
  [done]="✅ Готово."
  [bad_option]="неизвестная опция: %s (см. --help)"
  [bad_pattern]="неверное регулярное выражение: %s (пропускаю)"
  [bad_lang]="неверный язык: %s (ожидается 'en' или 'ru')"
  [no_tty]="интерактивный выбор требует TTY; передайте шаблоны явно"
  [pkg_name_parse_fail]="Предупреждение: не удалось разобрать корректное <name> из %s; использую имя каталога."
  [pkg_dup_basename]="Предупреждение: дублируется имя пакета '%s' (также объявлено в %s); игнорирую %s."
  [pkg_name_mismatch]="Примечание: пакет %s находится в %s (имя каталога отличается)."
  [warn_all_selected]="⚠ Выбраны все %d пакет(ов) в рабочем пространстве."
  [help_usage]="Использование: pack2rm [опции] [шаблон1 шаблон2 ...]"
  [help_desc]="Удаляет совпадающие пакеты ROS 2 из src/ текущего рабочего пространства\nи их артефакты (build/install/log), не затрагивая посторонние пакеты.\nШаблоны — регулярные выражения, сверяемые с полными именами пакетов."
  [help_run]="Скрипт нужно запускать из корня рабочего пространства ROS 2 (каталог,\nсодержащий src/, build/, install/, log/), или задать ROS2_WS."
  [help_interactive]="Если шаблоны не заданы, показывается интерактивный выбор. Требуется TTY."
  [help_options]="Опции:"
  [help_opt_i]="-i, --interactive   Принудительно показать выбор, даже если заданы шаблоны"
  [help_opt_n]="-n, --dry-run       Показать, что будет удалено; ничего не менять"
  [help_opt_l]="-l, --list          Вывести пакеты рабочего пространства и выйти"
  [help_opt_r]="-r, --rebuild       Пересобрать рабочее пространство после удаления"
  [help_opt_f]="-f, --force         Пропустить запрос подтверждения"
  [help_opt_apt]="    --no-apt        Не трогать системные (APT) пакеты"
  [help_opt_lang]="    --lang en|ru    Язык интерфейса: например, '--lang ru'"
  [help_opt_debug]="    --debug         Включить 'set -x' для отладки"
  [help_opt_h]="-h, --help          Показать справку и выйти с кодом 0"
  [help_keys_title]="Клавиши интерактивного выбора:"
  [help_keys_1]="  Введите номер рядом с пакетом, чтобы выбрать его; повторяйте для нескольких."
  [help_keys_2]="  Введите номер рядом с ALL, чтобы выбрать все пакеты."
  [help_keys_3]="  Введите номер рядом с DONE, чтобы подтвердить выбор."
  [help_keys_4]="  Введите номер рядом с QUIT, чтобы отменить и выйти."
  [lang_ru_name]="Русский"
  [lang_en_name]="English"
  [list_header]="Пакеты в %s:"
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
  local fmt="${MESSAGES[$key]:-$key}"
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

die() { echo -e "${RED}✗ pack2rm:${NC} $(t "$1" "${@:2}")" >&2; exit 1; }

usage() {
  echo -e "${CYAN}$(t help_usage)${NC}"
  echo
  echo -e "$(t help_desc)"
  echo
  echo -e "$(t help_run)"
  echo
  echo -e "$(t help_interactive)"
  echo
  echo -e "${YELLOW}$(t help_options)${NC}"
  echo -e "  ${GREEN}$(t help_opt_i)${NC}"
  echo -e "  ${GREEN}$(t help_opt_n)${NC}"
  echo -e "  ${GREEN}$(t help_opt_l)${NC}"
  echo -e "  ${GREEN}$(t help_opt_r)${NC}"
  echo -e "  ${GREEN}$(t help_opt_f)${NC}"
  echo -e "  ${GREEN}$(t help_opt_apt)${NC}"
  echo -e "  ${GREEN}$(t help_opt_lang)${NC}"
  echo -e "  ${GREEN}$(t help_opt_debug)${NC}"
  echo -e "  ${GREEN}$(t help_opt_h)${NC}"
  echo
  echo -e "${YELLOW}$(t help_keys_title)${NC}"
  echo -e "$(t help_keys_1)"
  echo -e "$(t help_keys_2)"
  echo -e "$(t help_keys_3)"
  echo -e "$(t help_keys_4)"
}

REBUILD=0
FORCE=0
DRY_RUN=0
LIST_ONLY=0
INTERACTIVE=0
NO_APT=0
DEBUG=0
LANG_OVERRIDE=""
PATTERNS=()

load_saved_language
select_messages
check_message_parity

while [ $# -gt 0 ]; do
  case "$1" in
    -i|--interactive) INTERACTIVE=1 ;;
    -n|--dry-run)     DRY_RUN=1 ;;
    -l|--list)        LIST_ONLY=1 ;;
    -r|--rebuild)     REBUILD=1 ;;
    -f|--force)       FORCE=1 ;;
    --no-apt)         NO_APT=1 ;;
    --debug)          DEBUG=1 ;;
    --lang)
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
    --)               shift; while [ $# -gt 0 ]; do PATTERNS+=("$1"); shift; done; break ;;
    -*)               die bad_option "$1" ;;
    *)                PATTERNS+=("$1") ;;
  esac
  shift
done

[ "$DEBUG" -eq 1 ] && set -x

if [ -z "$LANG_OVERRIDE" ] && [ ! -r "$CONFIG_FILE" ]; then
  interactive_language_menu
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

# Parse the <name> element from a package.xml. Returns the name on stdout,
# or an empty string if it cannot be parsed. Uses a tiny awk state machine
# rather than a full XML parser to keep dependencies minimal.
parse_pkg_name() {
  local xml="$1"
  # <name>...</name> on one line, with optional whitespace.
  awk '
    BEGIN { RS="<name>"; found=0 }
    NR>1 && !found {
      # RS consumed "<name>"; now read up to "</name>"
      split($0, a, "</name>")
      name = a[1]
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
      if (name != "") { print name; found=1; exit }
    }
  ' "$xml" 2>/dev/null || true
}

# Validate a parsed package name against REP-144: [a-z][a-z0-9_]*
# This prevents a malicious package.xml with <name>../../etc</name> from
# escaping the workspace on 'rm -rf'.
is_valid_pkg_name() {
  local n="$1"
  [[ "$n" =~ ^[a-z][a-z0-9_]*$ ]]
}

# ==============================================================================
# Workspace resolution
# ==============================================================================

resolve_workspace() {
  local root
  if [ -n "${ROS2_WS:-}" ]; then
    root="$ROS2_WS"
  else
    root="$PWD"
  fi

  if [ ! -d "$root/src" ]; then
    die ws_not_found "$root"
  fi

  for d in build install log; do
    if [ ! -d "$root/$d" ]; then
      echo -e "${YELLOW}⚠ $(t ws_warn_missing "$root/$d")${NC}" >&2
    fi
  done

  printf '%s\n' "$root"
}

WORKSPACE_ROOT=$(resolve_workspace)

# ==============================================================================
# Package discovery
# ==============================================================================

# The package name comes from package.xml's <name>, not the directory
# basename. WS_PATH_BY_NAME is keyed by that name.
declare -A WS_PATH_BY_NAME=()
declare -a WS_NAMES_SORTED=()

while IFS= read -r pkg_xml; do
  [ -n "$pkg_xml" ] || continue
  pkg_dir=$(dirname "$pkg_xml")
  # Skip a package.xml sitting directly in src/ (would make pkg_dir == src).
  if [ "$pkg_dir" = "$WORKSPACE_ROOT/src" ]; then
    continue
  fi
  pkg_name=$(parse_pkg_name "$pkg_xml")
  if [ -z "$pkg_name" ] || ! is_valid_pkg_name "$pkg_name"; then
    echo -e "${YELLOW}$(t pkg_name_parse_fail "$pkg_xml")${NC}" >&2
    pkg_name=$(basename "$pkg_dir")
    # If even the directory basename is invalid, skip the package entirely.
    if ! is_valid_pkg_name "$pkg_name"; then
      continue
    fi
  fi
  if [ -n "${WS_PATH_BY_NAME[$pkg_name]:-}" ]; then
    echo -e "${YELLOW}$(t pkg_dup_basename "$pkg_name" "${WS_PATH_BY_NAME[$pkg_name]}" "$pkg_dir")${NC}" >&2
    continue
  fi
  WS_PATH_BY_NAME["$pkg_name"]="$pkg_dir"
  # Note when the directory basename differs from the package name.
  if [ "$(basename "$pkg_dir")" != "$pkg_name" ]; then
    echo -e "${YELLOW}$(t pkg_name_mismatch "$pkg_name" "$pkg_dir")${NC}" >&2
  fi
done < <(find "$WORKSPACE_ROOT/src" -type f -name package.xml -print 2>/dev/null | sort)

WS_NAMES_SORTED=()
if [ "${#WS_PATH_BY_NAME[@]}" -gt 0 ]; then
  mapfile -t WS_NAMES_SORTED < <(printf '%s\n' "${!WS_PATH_BY_NAME[@]}" | sort)
fi

if [ "${#WS_NAMES_SORTED[@]}" -eq 0 ]; then
  die no_packages "$WORKSPACE_ROOT"
fi

if [ "$LIST_ONLY" -eq 1 ]; then
  echo -e "${CYAN}$(t list_header "$WORKSPACE_ROOT")${NC}"
  for n in "${WS_NAMES_SORTED[@]}"; do
    printf '  %s%-40s%s %s%s%s\n' \
      "$GREEN" "$n" "$NC" "$YELLOW" "${WS_PATH_BY_NAME[$n]}" "$NC"
  done
  exit 0
fi

# ==============================================================================
# Interactive selector (Bash built-in `select`)
# ==============================================================================

select_packages() {
  local -a chosen=()
  local -a menu=("${WS_NAMES_SORTED[@]}" "$(t menu_all)" "$(t menu_done)" "$(t menu_quit)")
  local opt i count dup c
  local confirmed=0

  count=${#WS_NAMES_SORTED[@]}

  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}" >&2
  echo -e "${YELLOW}📦 $(t menu_workspace "$WORKSPACE_ROOT")${NC}" >&2
  echo -e "${CYAN}$(t menu_packages "$count")${NC}" >&2
  for i in "${!WS_NAMES_SORTED[@]}"; do
    printf '  %s%3d)%s %s\n' "$GREEN" "$((i+1))" "$NC" "${WS_NAMES_SORTED[$i]}" >&2
  done
  echo >&2
  echo -e "${BLUE}  $((count+1))) $(t menu_all)${NC}" >&2
  echo -e "${BLUE}  $((count+2))) $(t menu_done)${NC}" >&2
  echo -e "${BLUE}  $((count+3))) $(t menu_quit)${NC}" >&2
  echo >&2
  echo -e "${CYAN}$(t menu_hint_pick)${NC}" >&2
  echo -e "${CYAN}$(t menu_hint_all)${NC}" >&2
  echo >&2

  # PS3 is global; use it for the prompt text.
  PS3="$(t menu_prompt)"
  select opt in "${menu[@]}"; do
    case "$opt" in
      "$(t menu_quit)")
        echo -e "${YELLOW}$(t cancelled)${NC}" >&2
        return 1
        ;;
      "$(t menu_done)")
        if [ "${#chosen[@]}" -eq 0 ]; then
          echo -e "${YELLOW}$(t nothing_selected)${NC}" >&2
          return 1
        fi
        confirmed=1
        break
        ;;
      "$(t menu_all)")
        chosen=("${WS_NAMES_SORTED[@]}")
        confirmed=1
        break
        ;;
      "")
        continue
        ;;
      *)
        dup=0
        for c in "${chosen[@]}"; do
          if [ "$c" = "$opt" ]; then
            dup=1
            break
          fi
        done
        if [ "$dup" -eq 0 ]; then
          chosen+=("$opt")
          echo -e "${GREEN}$(t menu_added "$opt" "${#chosen[@]}")${NC}" >&2
        else
          echo -e "${YELLOW}$(t menu_dup "$opt")${NC}" >&2
        fi
        ;;
    esac
  done

  # EOF without explicit DONE/ALL: treat as cancel.
  if [ "$confirmed" -eq 0 ]; then
    echo -e "${YELLOW}$(t cancelled)${NC}" >&2
    return 1
  fi

  printf '%s\n' "${chosen[@]}"
  return 0
}

# ==============================================================================
# Resolve selection
# ==============================================================================

declare -A MATCHED=()

if [ "$INTERACTIVE" -eq 1 ] || [ "${#PATTERNS[@]}" -eq 0 ]; then
  if [ ! -t 0 ]; then
    die no_tty
  fi

  selected_output=""
  if ! selected_output=$(select_packages); then
    echo -e "${YELLOW}$(t aborted)${NC}" >&2
    exit 0
  fi

  selected=()
  if [ -n "$selected_output" ]; then
    mapfile -t selected <<< "$selected_output"
  fi
  for n in "${selected[@]}"; do
    [ -n "$n" ] || continue
    # Only accept names we know about.
    if [ -n "${WS_PATH_BY_NAME[$n]:-}" ]; then
      MATCHED["$n"]=1
    fi
  done
else
  # Validate each pattern as a regex before using it.
  for pat in "${PATTERNS[@]}"; do
    # Distinguish "no match" (exit 1) from "invalid regex" (exit 2).
    rc=0
    [[ "" =~ ^(${pat})$ ]] || rc=$?
    if [ "$rc" -eq 2 ]; then
      echo -e "${YELLOW}$(t bad_pattern "$pat")${NC}" >&2
      continue
    fi
    for pkg in "${WS_NAMES_SORTED[@]}"; do
      if [[ "$pkg" =~ ^(${pat})$ ]]; then
        MATCHED["$pkg"]=1
      fi
    done
  done
fi

if [ "${#MATCHED[@]}" -eq 0 ]; then
  echo -e "${YELLOW}$(t no_match)${NC}" >&2
  exit 0
fi

# Warn when every package in the workspace is selected.
if [ "${#MATCHED[@]}" -eq "${#WS_NAMES_SORTED[@]}" ]; then
  echo -e "${YELLOW}$(t warn_all_selected "${#MATCHED[@]}")${NC}" >&2
fi

# ==============================================================================
# Sorted view of matched packages (deterministic plan output)
# ==============================================================================

MATCHED_SORTED=()
for pkg in "${WS_NAMES_SORTED[@]}"; do
  if [ -n "${MATCHED[$pkg]:-}" ]; then
    MATCHED_SORTED+=("$pkg")
  fi
done

# ==============================================================================
# APT candidates
# ==============================================================================

declare -A APT_TO_REMOVE=()
if [ "$NO_APT" -eq 0 ]; then
  ROS_DISTRO_NAME="${ROS_DISTRO:-}"
  if [ -z "$ROS_DISTRO_NAME" ]; then
    ROS_DISTRO_NAME=$(ls /opt/ros 2>/dev/null | sort | head -n1 || true)
    if [ -n "$ROS_DISTRO_NAME" ]; then
      echo -e "${YELLOW}⚠ \$ROS_DISTRO unset, assuming '$ROS_DISTRO_NAME' for APT lookup.${NC}" >&2
    fi
  fi
  if [ -n "$ROS_DISTRO_NAME" ] && command -v dpkg-query >/dev/null 2>&1; then
    declare -A INSTALLED_APT=()
    while IFS= read -r p; do
      if [ -n "$p" ]; then
        INSTALLED_APT["$p"]=1
      fi
    done < <(dpkg-query -W -f='${Package}\n' 2>/dev/null || true)
    for pkg in "${MATCHED_SORTED[@]}"; do
      c1="ros-${ROS_DISTRO_NAME}-${pkg}"
      c2="ros-${ROS_DISTRO_NAME}-${pkg//_/-}"
      if [ -n "${INSTALLED_APT[$c1]:-}" ]; then
        APT_TO_REMOVE["$c1"]=1
      fi
      if [ -n "${INSTALLED_APT[$c2]:-}" ]; then
        APT_TO_REMOVE["$c2"]=1
      fi
    done
  fi
fi

# ==============================================================================
# Plan
# ==============================================================================

echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"
echo -e "${CYAN}📋 $(t plan_workspace "$WORKSPACE_ROOT")${NC}"
echo -e "${MAGENTA}══════════════════════════════════════════════════════════════${NC}"

echo -e "${CYAN}$(t plan_selected)${NC}"
for pkg in "${MATCHED_SORTED[@]}"; do
  printf '  %s- %s%s\n' "$GREEN" "$pkg" "$NC"
done

echo -e "${CYAN}$(t plan_dirs)${NC}"
for pkg in "${MATCHED_SORTED[@]}"; do
  printf '  %s- %s%s\n' "$YELLOW" "${WS_PATH_BY_NAME[$pkg]}" "$NC"
done

if [ "${#APT_TO_REMOVE[@]}" -gt 0 ]; then
  echo -e "${CYAN}$(t plan_apt)${NC}"
  while IFS= read -r p; do
    if [ -n "$p" ]; then
      printf '  %s- %s%s\n' "$RED" "$p" "$NC"
    fi
  done < <(printf '%s\n' "${!APT_TO_REMOVE[@]}" | sort)
fi

if [ "$DRY_RUN" -eq 1 ]; then
  echo -e "${GREEN}$(t dry_run)${NC}"
  exit 0
fi

if [ "$FORCE" -eq 0 ]; then
  read_colored ans confirm
  ans="${ans:-Y}"
  [[ "$ans" =~ ^[Yy] ]] || { echo -e "${YELLOW}$(t aborted)${NC}"; exit 0; }
fi

# ==============================================================================
# Delete workspace packages
# ==============================================================================

for pkg in "${MATCHED_SORTED[@]}"; do
  pkg_dir="${WS_PATH_BY_NAME[$pkg]}"
  # Defensive check that pkg_dir is strictly below $WORKSPACE_ROOT/src.
  if [ -d "$pkg_dir" ] && [ "$pkg_dir" != "$WORKSPACE_ROOT/src" ]; then
    rm -rf -- "$pkg_dir"
    echo -e "${GREEN}✓ $(t removed "$pkg_dir")${NC}"
  fi
  # build/install artifact directories are named after the package name
  # from package.xml, which is now $pkg.
  for artifact in "$WORKSPACE_ROOT/build/$pkg" "$WORKSPACE_ROOT/install/$pkg"; do
    if [ -d "$artifact" ]; then
      rm -rf -- "$artifact"
      echo -e "${GREEN}✓ $(t removed_indent "$artifact")${NC}"
    fi
  done
  # log directories are named after the package name too.
  while IFS= read -r log_dir; do
    if [ -n "$log_dir" ] && [ -d "$log_dir" ]; then
      rm -rf -- "$log_dir"
      echo -e "${GREEN}✓ $(t removed_indent "$log_dir")${NC}"
    fi
  done < <(find "$WORKSPACE_ROOT/log" -type d -name "$pkg" -print 2>/dev/null | sort -u)
done

# ==============================================================================
# Delete APT packages
# ==============================================================================

if [ "${#APT_TO_REMOVE[@]}" -gt 0 ]; then
  echo -e "${CYAN}$(t apt_removing)${NC}"
  if ! sudo -n true 2>/dev/null; then
    echo -e "${YELLOW}$(t sudo_prompt)${NC}" >&2
  fi
  if sudo apt-get purge -y "${!APT_TO_REMOVE[@]}"; then
    sudo apt-get autoremove -y || true
  else
    echo -e "${RED}✗ apt-get purge failed${NC}" >&2
  fi
fi

# ==============================================================================
# Optional rebuild
# ==============================================================================

if [ "$REBUILD" -eq 1 ]; then
  if command -v colcon >/dev/null 2>&1; then
    echo -e "${CYAN}$(t rebuild)${NC}"
    if ( cd "$WORKSPACE_ROOT" && colcon build ); then
      echo -e "${GREEN}✓ $(t rebuilt)${NC}"
      printf '  source %s\n' "$WORKSPACE_ROOT/install/setup.bash"
    else
      echo -e "${RED}$(t rebuild_failed)${NC}" >&2
    fi
  else
    echo -e "${YELLOW}$(t colcon_missing)${NC}" >&2
  fi
else
  echo -e "${YELLOW}$(t no_refresh)${NC}"
fi

echo -e "${GREEN}✓ $(t done)${NC}"

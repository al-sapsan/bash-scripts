#!/bin/bash -
#===============================================================================
#
#          FILE: rm2ws.sh
#
#         USAGE: ./rm2ws.sh
#
#   DESCRIPTION: A small, safe Bash utility for removing ROS 2 packages from a `colcon`
#   workspace (`src/`, `build/`, `install/`, `log/`) without touching unrelated
#   packages. Optionally removes matching system (APT) packages and rebuilds the
#   workspace. Includes an interactive selector: `fzf` if available, otherwise a
#   built-in numbered menu.
#
#       OPTIONS: ---
#  REQUIREMENTS: ---
#          BUGS: ---
#         NOTES: ---
#        AUTHOR: Oleg Sokolov (Al`Sapsan), 
#        GITHUB: https://github.com/al-sapsan  
#       CREATED: 12/26/2026 15:22:20
#      REVISION: 1
#===============================================================================

#!/usr/bin/env bash
# rm2ws — remove ROS 2 packages from a colcon workspace safely.
# See README.md for details.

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
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/rm2ws"
CONFIG_FILE="$CONFIG_DIR/lang"

# ==============================================================================
# i18n helpers
# ==============================================================================
declare -A MESSAGES_EN=(
  [banner_title]="ROS 2 WORKSPACE PACKAGE REMOVER"
  [banner_sub]="rm2ws — safe removal of colcon workspace packages"
  [lang_prompt]="Select interface language:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Invalid choice. Please enter 1 or 2."
  [lang_saved]="Language saved. You can change it later with --lang en|ru."
  [ws_not_found]="The target directory not found: %s/src"
  [ws_warn_missing]="Warning: %s not found; nothing to clean there."
  [no_packages]="The target directory not found: no packages (package.xml) under %s/src"
  [no_match]="No packages matched."
  [aborted]="❎ Aborted. No changes made."
  [cancelled]="❌ Cancelled."
  [nothing_selected]="Nothing selected."
  [menu_workspace]="Workspace: %s"
  [menu_packages]="Packages (%d):"
  [menu_hint_pick]="Pick a package by number, then choose DONE (2) when finished."
  [menu_hint_all]="1 = ALL (select every package), 2 = DONE, 3 = QUIT."
  [menu_all]="--- ALL ---"
  [menu_done]="--- DONE ---"
  [menu_quit]="--- QUIT ---"
  [menu_prompt]="Select> "
  [menu_added]="  + %s (total: %d)"
  [menu_dup]="  (already selected: %s)"
  [menu_invalid]="Invalid choice. Enter a package number, or 1=ALL, 2=DONE, 3=QUIT."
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
  [colcon_missing]="colcon not found; skipping rebuild."
  [no_refresh]="Note: environment not refreshed. Run 'colcon build' or re-source install/setup.bash."
  [done]="✅ Done."
  [bad_option]="unknown option: %s (try --help)"
  [no_tty]="no patterns given and stdin is not a TTY; pass patterns explicitly"
  [help_usage]="Usage: rm2ws [options] [pattern1 pattern2 ...]"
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
  [help_opt_lang]="    --lang en|ru     Interface language: for Russian type '--lang ru'"
  [help_opt_debug]="    --debug         Enable 'set -x' for troubleshooting"
  [help_opt_h]="-h, --help          Show this help and exit 0"
  [help_keys_title]="Interactive selector keys:"
  [help_keys_1]="  Enter a package number (4, 5, 6, ...) to toggle a package; repeat for more."
  [help_keys_2]="  1  — ALL: select every package."
  [help_keys_3]="  2  — DONE: confirm the current selection."
  [help_keys_4]="  3  — QUIT: cancel and exit."
  [lang_ru_name]="Russian"
  [lang_en_name]="English"
  [list_header]="Packages in %s:"
)

declare -A MESSAGES_RU=(
  [banner_title]="УДАЛЕНИЕ ПАКЕТОВ ROS 2 ИЗ РАБОЧЕГО ПРОСТРАНСТВА"
  [banner_sub]="rm2ws — безопасное удаление пакетов colcon"
  [lang_prompt]="Выберите язык интерфейса:"
  [lang_en]="English"
  [lang_ru]="Русский"
  [lang_invalid]="Неверный выбор. Введите 1 или 2."
  [lang_saved]="Язык сохранён. Изменить можно флагом --lang en|ru."
  [ws_not_found]="Целевой каталог не найден: %s/src"
  [ws_warn_missing]="Предупреждение: %s не найден; чистить нечего."
  [no_packages]="Целевой каталог не найден: нет пакетов (package.xml) в %s/src"
  [no_match]="Совпадений нет."
  [aborted]="❎ Отменено. Изменений нет."
  [cancelled]="❌ Отменено."
  [nothing_selected]="Ничего не выбрано."
  [menu_workspace]="Рабочее пространство: %s"
  [menu_packages]="Пакеты (%d):"
  [menu_hint_pick]="Выберите пакет по номеру, затем DONE (2) для завершения."
  [menu_hint_all]="1 = ALL (выбрать все), 2 = DONE, 3 = QUIT."
  [menu_all]="--- ALL ---"
  [menu_done]="--- DONE ---"
  [menu_quit]="--- QUIT ---"
  [menu_prompt]="Выбор> "
  [menu_added]="  + %s (всего: %d)"
  [menu_dup]="  (уже выбран: %s)"
  [menu_invalid]="Неверный выбор. Введите номер пакета, или 1=ALL, 2=DONE, 3=QUIT."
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
  [colcon_missing]="colcon не найден; пересборка пропущена."
  [no_refresh]="Примечание: окружение не обновлено. Выполните 'colcon build' или переисточьте install/setup.bash."
  [done]="✅ Готово."
  [bad_option]="неизвестная опция: %s (см. --help)"
  [no_tty]="шаблоны не заданы, а stdin не является TTY; передайте шаблоны явно"
  [help_usage]="Использование: rm2ws [опции] [шаблон1 шаблон2 ...]"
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
  [help_opt_lang]="    --lang en|ru     Язык интерфейса: то есть для английского: '--lang en'"
  [help_opt_debug]="    --debug         Включить 'set -x' для отладки"
  [help_opt_h]="-h, --help          Показать справку и выйти с кодом 0"
  [help_keys_title]="Клавиши интерактивного выбора:"
  [help_keys_1]="  Введите номер пакета (4, 5, 6, ...) чтобы выбрать пакет; повторяйте для нескольких."
  [help_keys_2]="  1  — ALL: выбрать все пакеты."
  [help_keys_3]="  2  — DONE: подтвердить текущий выбор."
  [help_keys_4]="  3  — QUIT: отмена и выход."
  [lang_ru_name]="Русский"
  [lang_en_name]="English"
  [list_header]="Пакеты в %s:"
)

declare -A MESSAGES=()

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
  printf '║  %-58s  ║\n' "$(t banner_title)"
  printf '║  %-58s  ║\n' "$(t banner_sub)"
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

die() { echo -e "${RED}✗ rm2ws:${NC} $(t "$1" "${@:2}")" >&2; exit 1; }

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

for arg in "$@"; do
  case "$arg" in
    --lang=*) LANG_OVERRIDE="${arg#--lang=}" ;;
  esac
done
if [ -n "$LANG_OVERRIDE" ]; then
  case "$LANG_OVERRIDE" in
    en|ru) LANG_CODE="$LANG_OVERRIDE" ;;
  esac
fi
load_saved_language
if [ -n "$LANG_OVERRIDE" ]; then
  case "$LANG_OVERRIDE" in
    en|ru) LANG_CODE="$LANG_OVERRIDE" ;;
  esac
fi
select_messages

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
        *) die lang_invalid ;;
      esac
      ;;
    --lang=*)
      LANG_OVERRIDE="${1#--lang=}"
      case "$LANG_OVERRIDE" in
        en|ru) LANG_CODE="$LANG_OVERRIDE"; select_messages; save_language ;;
        *) die lang_invalid ;;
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

declare -A WS_PATH_BY_NAME=()
declare -a WS_NAMES_SORTED=()

while IFS= read -r pkg_xml; do
  [ -n "$pkg_xml" ] || continue
  pkg_dir=$(dirname "$pkg_xml")
  pkg_name=$(basename "$pkg_dir")
  if [ -z "${WS_PATH_BY_NAME[$pkg_name]:-}" ]; then
    WS_PATH_BY_NAME["$pkg_name"]="$pkg_dir"
  fi
done < <(find "$WORKSPACE_ROOT/src" -type f -name package.xml -print 2>/dev/null | sort)

IFS=$'\n' read -r -d '' -a WS_NAMES_SORTED \
  < <(printf '%s\n' "${!WS_PATH_BY_NAME[@]}" | sort && printf '\0') || true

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
# Interactive selector — fixed commands 1/2/3, packages start at 4
# ==============================================================================

select_packages() {
  local -a chosen=()
  local count i choice n idx dup c

  count=${#WS_NAMES_SORTED[@]}

  echo -e "${CYAN}══════════════════════════════════════════════════════════════${NC}" >&2
  echo -e "${YELLOW}📦 $(t menu_workspace "$WORKSPACE_ROOT")${NC}" >&2
  echo -e "${CYAN}$(t menu_packages "$count")${NC}" >&2
  for i in "${!WS_NAMES_SORTED[@]}"; do
    printf '  %s%3d)%s %s\n' "$GREEN" "$((i+4))" "$NC" "${WS_NAMES_SORTED[$i]}" >&2
  done
  echo >&2
  echo -e "${BLUE}   1) $(t menu_all)${NC}" >&2
  echo -e "${BLUE}   2) $(t menu_done)${NC}" >&2
  echo -e "${BLUE}   3) $(t menu_quit)${NC}" >&2
  echo >&2
  echo -e "${CYAN}$(t menu_hint_pick)${NC}" >&2
  echo -e "${CYAN}$(t menu_hint_all)${NC}" >&2
  echo >&2

  while :; do
    printf '%s' "$(t menu_prompt)" >&2
    if ! IFS= read -r choice; then
      echo -e "${YELLOW}$(t cancelled)${NC}" >&2
      return 1
    fi

    # Trim whitespace
    choice="${choice#"${choice%%[![:space:]]*}"}"
    choice="${choice%"${choice##*[![:space:]]}"}"
    [ -z "$choice" ] && continue

    case "$choice" in
      1)
        chosen=("${WS_NAMES_SORTED[@]}")
        break
        ;;
      2)
        if [ "${#chosen[@]}" -eq 0 ]; then
          echo -e "${YELLOW}$(t nothing_selected)${NC}" >&2
          return 1
        fi
        break
        ;;
      3)
        echo -e "${YELLOW}$(t cancelled)${NC}" >&2
        return 1
        ;;
      *)
        if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 4 ]; then
          idx=$((choice - 4))
          if [ "$idx" -ge 0 ] && [ "$idx" -lt "$count" ]; then
            n="${WS_NAMES_SORTED[$idx]}"
            dup=0
            for c in "${chosen[@]}"; do
              [ "$c" = "$n" ] && { dup=1; break; }
            done
            if [ "$dup" -eq 0 ]; then
              chosen+=("$n")
              echo -e "${GREEN}$(t menu_added "$n" "${#chosen[@]}")${NC}" >&2
            else
              echo -e "${YELLOW}$(t menu_dup "$n")${NC}" >&2
            fi
          else
            echo -e "${RED}$(t menu_invalid)${NC}" >&2
          fi
        else
          echo -e "${RED}$(t menu_invalid)${NC}" >&2
        fi
        ;;
    esac
  done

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
  mapfile -t selected <<< "$selected_output"
  for n in "${selected[@]}"; do
    [ -n "$n" ] && MATCHED["$n"]=1
  done
else
  for pat in "${PATTERNS[@]}"; do
    for pkg in "${WS_NAMES_SORTED[@]}"; do
      if [[ "$pkg" =~ ^(${pat})$ ]]; then
        MATCHED["$pkg"]=1
      fi
    done
  done
fi

if [ "${#MATCHED[@]}" -eq 0 ]; then
  echo -e "${YELLOW}$(t no_match)${NC}"
  exit 0
fi

# ==============================================================================
# APT candidates
# ==============================================================================

declare -A APT_TO_REMOVE=()
if [ "$NO_APT" -eq 0 ]; then
  ROS_DISTRO_NAME="${ROS_DISTRO:-}"
  if [ -z "$ROS_DISTRO_NAME" ]; then
    ROS_DISTRO_NAME=$(ls /opt/ros 2>/dev/null | sort | head -n1 || true)
    [ -n "$ROS_DISTRO_NAME" ] && \
      echo -e "${YELLOW}⚠ \$ROS_DISTRO unset, assuming '$ROS_DISTRO_NAME' for APT lookup.${NC}" >&2
  fi
  if [ -n "$ROS_DISTRO_NAME" ] && command -v dpkg-query >/dev/null 2>&1; then
    declare -A INSTALLED_APT=()
    while IFS= read -r p; do
      [ -n "$p" ] && INSTALLED_APT["$p"]=1
    done < <(dpkg-query -W -f='${Package}\n' 2>/dev/null || true)
    for pkg in "${!MATCHED[@]}"; do
      c1="ros-${ROS_DISTRO_NAME}-${pkg}"
      c2="ros-${ROS_DISTRO_NAME}-${pkg//_/-}"
      [ -n "${INSTALLED_APT[$c1]:-}" ] && APT_TO_REMOVE["$c1"]=1
      [ -n "${INSTALLED_APT[$c2]:-}" ] && APT_TO_REMOVE["$c2"]=1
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
for pkg in "${!MATCHED[@]}"; do
  printf '  %s- %s%s\n' "$GREEN" "$pkg" "$NC"
done

echo -e "${CYAN}$(t plan_dirs)${NC}"
for pkg in "${!MATCHED[@]}"; do
  printf '  %s- %s%s\n' "$YELLOW" "${WS_PATH_BY_NAME[$pkg]}" "$NC"
done

if [ "${#APT_TO_REMOVE[@]}" -gt 0 ]; then
  echo -e "${CYAN}$(t plan_apt)${NC}"
  for p in "${!APT_TO_REMOVE[@]}"; do
    printf '  %s- %s%s\n' "$RED" "$p" "$NC"
  done
fi

if [ "$DRY_RUN" -eq 1 ]; then
  echo -e "${GREEN}$(t dry_run)${NC}"
  exit 0
fi

if [ "$FORCE" -eq 0 ]; then
  IFS= read -r -p "$(echo -e "${CYAN}$(t confirm)${NC}")" ans || ans=""
  ans=${ans:-Y}
  [[ "$ans" =~ ^[Yy] ]] || { echo -e "${YELLOW}$(t aborted)${NC}"; exit 0; }
fi

# ==============================================================================
# Delete workspace packages
# ==============================================================================

for pkg in "${!MATCHED[@]}"; do
  pkg_dir="${WS_PATH_BY_NAME[$pkg]}"
  if [ -d "$pkg_dir" ]; then
    rm -rf -- "$pkg_dir"
    echo -e "${GREEN}✓ $(t removed "$pkg_dir")${NC}"
  fi
  for artifact in "$WORKSPACE_ROOT/build/$pkg" "$WORKSPACE_ROOT/install/$pkg"; do
    [ -d "$artifact" ] && { rm -rf -- "$artifact"; echo -e "${GREEN}✓ $(t removed_indent "$artifact")${NC}"; }
  done
  while IFS= read -r log_dir; do
    [ -n "$log_dir" ] && { rm -rf -- "$log_dir"; echo -e "${GREEN}✓ $(t removed_indent "$log_dir")${NC}"; }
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
  sudo apt purge -y "${!APT_TO_REMOVE[@]}" || true
  sudo apt autoremove -y || true
fi

# ==============================================================================
# Optional rebuild
# ==============================================================================

if [ "$REBUILD" -eq 1 ]; then
  if command -v colcon >/dev/null 2>&1; then
    echo -e "${CYAN}$(t rebuild)${NC}"
    ( cd "$WORKSPACE_ROOT" && colcon build )
    echo -e "${GREEN}✓ $(t rebuilt)${NC}"
    printf '  source %s\n' "$WORKSPACE_ROOT/install/setup.bash"
  else
    echo -e "${YELLOW}$(t colcon_missing)${NC}" >&2
  fi
else
  echo -e "${YELLOW}$(t no_refresh)${NC}"
fi

echo -e "${GREEN}✓ $(t done)${NC}"

#!/bin/bash
# =============================================================================
# Lab4Ros RPi Setup Script v1.1
# Назначение: базовая настройка Raspberry Pi 5 для лаборатории
# ROS 2 устанавливается отдельно после этого скрипта
# =============================================================================

set -e

# =========================================================================
# 0. ПЕРЕМЕННЫЕ (настроить перед запуском)
# =========================================================================
HOSTNAME="${1:-alpha-01}"
STATIC_IP="${2:-192.168.0.50}"
GATEWAY="192.168.0.1"
DNS1="1.1.1.1"
DNS2="1.0.0.1"
LAB_SERV="192.168.0.10"

# Цвета
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log() { echo -e "${GREEN}[$(date +%H:%M:%S)]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
err() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# =========================================================================
# 1. ПРОВЕРКИ
# =========================================================================
if [ "$EUID" -eq 0 ]; then
    err "Не запускайте от root. Скрипт использует sudo где нужно."
fi

if [ ! -f /boot/firmware/config.txt ]; then
    err "Скрипт предназначен для Raspberry Pi 5 с Ubuntu 24.04."
fi

log "=== Lab4Ros RPi Setup v1.1 ==="
log "Hostname: $HOSTNAME"
log "Static IP: $STATIC_IP"
log "==============================="

# =========================================================================
# 2. HOSTNAME
# =========================================================================
log "Установка hostname: $HOSTNAME..."
sudo hostnamectl set-hostname "$HOSTNAME"

# =========================================================================
# 3. СТАТИЧЕСКИЙ IP
# =========================================================================
log "Настройка статического IP: $STATIC_IP..."
INTERFACE=$(ip -br a | grep -v lo | grep -v wlan | grep UP | awk '{print $1}' | head -1)
if [ -z "$INTERFACE" ]; then
    INTERFACE="eth0"
    warn "Интерфейс не определён, использую eth0"
fi
log "Интерфейс: $INTERFACE"

sudo tee /etc/netplan/50-cloud-init.yaml > /dev/null << EOF
network:
  ethernets:
    $INTERFACE:
      dhcp4: no
      addresses:
        - $STATIC_IP/24
      routes:
        - to: default
          via: $GATEWAY
      nameservers:
        addresses:
          - $DNS1
          - $DNS2
  version: 2
EOF

sudo netplan apply
log "IP установлен: $(hostname -I | awk '{print $1}')"

# =========================================================================
# 4. SSH: ПАРОЛЬ
# =========================================================================
log "Настройка SSH (PasswordAuthentication yes)..."
sudo sed -i 's/PasswordAuthentication no/PasswordAuthentication yes/' /etc/ssh/sshd_config.d/50-cloud-init.conf 2>/dev/null || \
    echo "PasswordAuthentication yes" | sudo tee /etc/ssh/sshd_config.d/99-lab4ros.conf > /dev/null
sudo systemctl restart ssh

# =========================================================================
# 5. /ETC/HOSTS
# =========================================================================
log "Добавление lab-serv в /etc/hosts..."
grep -q "$LAB_SERV" /etc/hosts || echo "$LAB_SERV lab-serv" | sudo tee -a /etc/hosts

# =========================================================================
# 6. ВЕНТИЛЯТОР (строки в начало, до vc4-kms-v3d)
# =========================================================================
log "Настройка вентилятора..."
FAN_LINES="dtparam=fan_temp0=50000,fan_temp0_hyst=5000,fan_temp0_speed=75
dtparam=fan_temp1=60000,fan_temp1_hyst=5000,fan_temp1_speed=125
dtparam=fan_temp2=67000,fan_temp2_hyst=5000,fan_temp2_speed=175
dtparam=fan_temp3=70000,fan_temp3_hyst=5000,fan_temp3_speed=255"

if ! grep -q "fan_temp0" /boot/firmware/config.txt; then
    # Вставить строки вентилятора после [all] и до остальных dtparam
    sudo sed -i "/^\[all\]/a $FAN_LINES" /boot/firmware/config.txt
    log "Строки вентилятора добавлены в config.txt"
else
    log "Вентилятор уже настроен."
fi

# =========================================================================
# 7. БАЗОВОЕ ПО
# =========================================================================
log "Обновление системы..."
sudo apt update -qq
sudo apt upgrade -y -qq

log "Установка базового ПО..."
sudo apt install -y -qq zsh tmux htop ncdu jq neovim curl wget git

# Oh My Zsh
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    log "Установка Oh My Zsh..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi

# Плагины zsh
sudo apt install -y -qq zsh-autosuggestions zsh-syntax-highlighting

# Утилиты
sudo apt install -y -qq fzf fd-find bat eza zoxide
mkdir -p ~/.local/bin
ln -sf /usr/bin/batcat ~/.local/bin/bat
ln -sf /usr/bin/fdfind ~/.local/bin/fd

# Yazi
if ! command -v yazi &> /dev/null; then
    sudo snap install yazi --classic 2>/dev/null || warn "Yazi не установлен (snap недоступен)"
fi

# libraspberrypi-bin (температура)
sudo apt install -y -qq libraspberrypi-bin

# Смена шелла
sudo chsh -s /usr/bin/zsh "$USER"

# =========================================================================
# 8. КОНФИГИ С LAB-SERV
# =========================================================================
log "Загрузка конфигов с lab-serv..."

if ping -c 1 -W 2 "$LAB_SERV" > /dev/null 2>&1; then
    scp -o StrictHostKeyChecking=no "rosdev@$LAB_SERV:/opt/lab-infra/templates/rpi/.zshrc" ~/.zshrc 2>/dev/null && \
        log ".zshrc загружен" || warn ".zshrc не загружен"
    scp -o StrictHostKeyChecking=no "rosdev@$LAB_SERV:~/.tmux.conf" ~/ 2>/dev/null && \
        log ".tmux.conf загружен" || warn ".tmux.conf не загружен"
    scp -o StrictHostKeyChecking=no "rosdev@$LAB_SERV:~/.vimrc" ~/ 2>/dev/null && \
        log ".vimrc загружен" || warn ".vimrc не загружен"
else
    warn "lab-serv недоступен — конфиги не скопированы"
    # Базовый .zshrc если сервер недоступен
    cat << 'ZSHEOF' > ~/.zshrc
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
export PATH="$HOME/.local/bin:$HOME/bin:/usr/local/bin:/usr/local/sbin:$PATH"
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git docker systemd ssh history command-not-found)
source $ZSH/oh-my-zsh.sh
NEWLINE=$'\n'
PROMPT="${PROMPT}${NEWLINE}❯ "
source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh 2>/dev/null
source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh 2>/dev/null
alias ls='eza --icons --group-directories-first --color=always'
alias ll='eza -la --icons --group-directories-first --header --color=always'
alias cat='batcat --paging=never --style=plain'; alias grep='rg --color=auto'
alias h='htop'; alias du='ncdu'; alias df='df -h'; alias free='free -h'
alias cl='clear'; alias ..='cd ..'; alias ...='cd ../..'
alias reload='source ~/.zshrc'; alias vi='nvim'; alias vim='nvim'
alias g='git'; alias gs='git status'; alias gl='git log --oneline -10'
alias gd='git diff'; alias gc='git commit -m'; alias ga='git add'
alias gp='git push'; alias gpl='git pull'
alias ssh-serv='ssh rosdev@192.168.0.10'
alias ssh-host='ssh a2141@192.168.0.20'
alias ssh-dev='ssh rosdev@192.168.0.25'
alias ssh-term='ssh a2141@192.168.0.30'
alias ssh-tab='ssh -p 8022 u0_a344@192.168.0.40'
alias ts='tmux new -s'; alias ta='tmux attach'
export PAGER='batcat'
export HISTSIZE=10000; export SAVEHIST=10000; export HISTFILE=~/.zsh_history
setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE SHARE_HISTORY
echo ""
echo "Lab4Ros Robot — $(hostname)"
echo "────────────────────────────────"
echo "   IP     : $(hostname -I | awk '{print $1}')"
echo "   Temp   : $(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null | awk '{printf "%.1f C", $1/1000}' || echo 'N/A')"
echo "────────────────────────────────"
echo ""
ZSHEOF
fi

# =========================================================================
# 9. I2C
# =========================================================================
log "Включение I2C..."
grep -q "dtparam=i2c_arm=on" /boot/firmware/config.txt || \
    echo "dtparam=i2c_arm=on" | sudo tee -a /boot/firmware/config.txt
sudo apt install -y -qq i2c-tools python3-smbus

# =========================================================================
# 10. ФИНАЛ
# =========================================================================
log ""
log "=== Базовая установка завершена ==="
log "Hostname : $(hostname)"
log "IP       : $(hostname -I | awk '{print $1}')"
log "I2C      : включён"
log "Температура: $(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null | awk '{printf "%.1f C", $1/1000}' || echo 'N/A')"
log ""
log "Следующие шаги:"
log "  1. sudo reboot"
log "  2. Установка ROS 2 Jazzy (отдельный скрипт)"
log "  3. sudo i2cdetect -y 1"

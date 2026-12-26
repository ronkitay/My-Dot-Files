#!/bin/bash

SCRIPT_DIR=$(dirname "$0")

CONFIG_DIR="${HOME}/.config/ron"

HOMEBREW_CONFIG_FILE="${CONFIG_DIR}/homebrew"

: "${BRIGHT:=$'\033[1m'}"
: "${GREEN:=$'\033[32m'}"
: "${RED:=$'\033[31m'}"
: "${WHITE:=$'\033[37m'}"
: "${NORMAL:=$'\033[0m'}"

function logStep() {
    echo "${BRIGHT}${GREEN}Step ${CURRENT_STEP}/${STEP_COUNT}: $1${NORMAL}"
    CURRENT_STEP=$((CURRENT_STEP + 1))
}

function findBrew() {
    if command -v brew >/dev/null 2>&1; then
        command -v brew
        return 0
    fi
    for candidate in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
        if [ -x "$candidate" ]; then
            echo "$candidate"
            return 0
        fi
    done
}

function installOrUpdateHomebrew() {
    logStep "Installing/Updating Homebrew - https://brew.sh/"
    local brew_bin
    brew_bin=$(findBrew)

    if [ -n "$brew_bin" ]; then
        eval "$("$brew_bin" shellenv)"
        brew update
    else
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        brew_bin=$(findBrew)
        if [ -z "$brew_bin" ]; then
            echo "${BRIGHT}${RED}Homebrew installation failed - brew not found${NORMAL}"
            exit 1
        fi
        eval "$("$brew_bin" shellenv)"
    fi
}

function installOrUpdateFormulae() {
    local title=$1
    local url=$2
    local formula=$3
    local tap=$4
    local target=$formula

    logStep "Installing/Updating $title ($formula) - $url"

    if [ -z "$tap" ] && [[ "$formula" == */*/* ]]; then
        tap="${formula%/*}"
    fi

    if [ -n "$tap" ]; then
        if ! brew tap | grep -Fxq "$tap"; then
            if ! brew tap "$tap"; then
                FAILED_FORMULAE+=("$formula")
                return 1
            fi
        fi
        if brew command trust >/dev/null 2>&1; then
            if ! brew trust --tap "$tap"; then
                FAILED_FORMULAE+=("$formula")
                return 1
            fi
        fi
        if [[ "$formula" != */* ]]; then
            target="$tap/$formula"
        fi
    fi

    if brew list "$target" >/dev/null 2>&1; then
        brew upgrade "$target" || FAILED_FORMULAE+=("$formula")
    else
        brew install "$target" || FAILED_FORMULAE+=("$formula")
    fi
}

if [ ! -f "${HOMEBREW_CONFIG_FILE}" ]; then
    echo "${BRIGHT}Could not find the config file ${RED}${HOMEBREW_CONFIG_FILE}${WHITE} - aborting${NORMAL}"
    exit 1
fi

input_file="${HOMEBREW_CONFIG_FILE}"
STEP_COUNT=$(( $(grep -Ec '[^[:space:]]' "$input_file") + 1 ))
CURRENT_STEP=1
FAILED_FORMULAE=()

installOrUpdateHomebrew

while IFS=';' read -r -u 3 title url formula tap || [ -n "$title" ]; do
    [ -z "$title" ] && continue
    [ -z "$formula" ] && continue

    installOrUpdateFormulae "$title" "$url" "$formula" "$tap" 3<&-
done 3< "$input_file"

if [ "${#FAILED_FORMULAE[@]}" -gt 0 ]; then
    echo "${BRIGHT}${RED}Failed to install/upgrade: ${FAILED_FORMULAE[*]}${NORMAL}"
    exit 1
fi

# logStep "Installing/Updating asdf plugins - ${SCRIPT_DIR}/install-asdf-plugins.sh"
#${SCRIPT_DIR}/install-asdf-plugins.sh

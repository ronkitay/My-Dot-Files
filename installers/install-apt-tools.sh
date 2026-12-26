#!/bin/sh

SCRIPT_DIR=$(dirname "$0")

CONFIG_DIR="${HOME}/.config/ron"

APT_CONFIG_FILE="${CONFIG_DIR}/apt-get"

BRIGHT=$(printf '\033[1m')
GREEN=$(printf '\033[32m')
RED=$(printf '\033[31m')
WHITE=$(printf '\033[37m')
NORMAL=$(printf '\033[0m')

logStep() {
    echo "${BRIGHT}${GREEN}Step ${CURRENT_STEP}/${STEP_COUNT}: $1${NORMAL}"
    CURRENT_STEP=$((CURRENT_STEP + 1))
}

installOrUpdateApt() {
    logStep "Updating apt package lists"
    sudo apt-get update
}

installOrUpdatePackage() {
    title=$1
    url=$2
    package=$3

    logStep "Installing/Updating $title ($package) - $url"

    if dpkg-query -W -f='${Status}\n' "$package" 2>/dev/null | grep -qx 'install ok installed'; then
        sudo apt-get install --only-upgrade -y "$package" || FAILED_PACKAGES="${FAILED_PACKAGES} ${package}"
    else
        sudo apt-get install -y "$package" || FAILED_PACKAGES="${FAILED_PACKAGES} ${package}"
    fi
}

if [ ! -f "${APT_CONFIG_FILE}" ]; then
    echo "${BRIGHT}Could not find the config file ${RED}${APT_CONFIG_FILE}${WHITE} - aborting${NORMAL}"
    exit 1
fi

input_file="${APT_CONFIG_FILE}"
STEP_COUNT=$(( $(grep -Ec '[^[:space:]]' "$input_file") + 1 ))
CURRENT_STEP=1
FAILED_PACKAGES=""

installOrUpdateApt

while IFS=';' read -r title url package _ <&3 || [ -n "$title" ]; do
    [ -z "$title" ] && continue
    [ -z "$package" ] && continue

    installOrUpdatePackage "$title" "$url" "$package" 3<&-
done 3< "$input_file"

if [ -n "$FAILED_PACKAGES" ]; then
    echo "${BRIGHT}${RED}Failed to install/upgrade:${FAILED_PACKAGES}${NORMAL}"
    exit 1
fi

# logStep "Installing/Updating asdf plugins - ${SCRIPT_DIR}/install-asdf-plugins.sh"
#${SCRIPT_DIR}/install-asdf-plugins.sh

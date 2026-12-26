#!/bin/bash

CONFIG_DIR="${HOME}/.config/ron"

ASDF_PLUGIN_CONFIG_FILE="${CONFIG_DIR}/asdf-plugins"
ASDF_VERSIONS_CONFIG_FILE="${CONFIG_DIR}/asdf-versions"
ASDF_GLOBALS_CONFIG_FILE="${CONFIG_DIR}/asdf-globals"

: "${BRIGHT:=$'\033[1m'}"
: "${BLUE:=$'\033[34m'}"
: "${RED:=$'\033[31m'}"
: "${WHITE:=$'\033[37m'}"
: "${NORMAL:=$'\033[0m'}"

CURRENT_STEP=1
FAILED_ITEMS=()

function logStep() {
    echo "${BRIGHT}${BLUE}asdf plugin setup ${CURRENT_STEP}/${STEP_COUNT}: $1${NORMAL}"
    CURRENT_STEP=$((CURRENT_STEP + 1))
}

function installPlugin() {
    local title=$1
    local plugin=$2
    local url=$3

    if asdf plugin list 2>/dev/null | grep -Fxq "$plugin"; then
        logStep "Updating plugin ${title}"
        asdf plugin update "$plugin" || FAILED_ITEMS+=("plugin:${plugin}")
    else
        logStep "Installing plugin ${title}"
        if [ -z "$url" ]; then
            asdf plugin add "$plugin" || FAILED_ITEMS+=("plugin:${plugin}")
        else
            asdf plugin add "$plugin" "$url" || FAILED_ITEMS+=("plugin:${plugin}")
        fi
    fi
}

function installVersion() {
    local plugin=$1
    local version=$2

    logStep "Installing/Updating $plugin $version"
    asdf install "$plugin" "$version" || FAILED_ITEMS+=("install:${plugin}@${version}")
}

function setGlobalVersion() {
    local plugin=$1
    local version=$2

    logStep "Setting $version as the Global version for $plugin"
    asdf set --home "$plugin" "$version" || FAILED_ITEMS+=("global:${plugin}@${version}")
}

function validateConfiguration() {
    if [ ! -f "${ASDF_PLUGIN_CONFIG_FILE}" ]; then
        echo "${BRIGHT}Could not find the config file ${RED}${ASDF_PLUGIN_CONFIG_FILE}${WHITE} - aborting${NORMAL}"
        exit 1
    fi

    if [ ! -f "${ASDF_VERSIONS_CONFIG_FILE}" ]; then
        echo "${BRIGHT}Could not find the config file ${RED}${ASDF_VERSIONS_CONFIG_FILE}${WHITE} - aborting${NORMAL}"
        exit 1
    fi
}

function installPlugins() {
    while IFS=';' read -r -u 3 title plugin url || [ -n "$title" ]; do
        [ -z "$title" ] && continue
        [ -z "$plugin" ] && continue

        installPlugin "$title" "$plugin" "$url" 3<&-
    done 3< "$ASDF_PLUGIN_CONFIG_FILE"
}

function installVersions() {
    while IFS=';' read -r -u 3 plugin version || [ -n "$plugin" ]; do
        [ -z "$plugin" ] && continue
        [ -z "$version" ] && continue

        installVersion "$plugin" "$version" 3<&-
    done 3< "$ASDF_VERSIONS_CONFIG_FILE"
}

function setGlobals() {
    if [ -f "${ASDF_GLOBALS_CONFIG_FILE}" ]; then
        while IFS=';' read -r -u 3 plugin version || [ -n "$plugin" ]; do
            [ -z "$plugin" ] && continue
            [ -z "$version" ] && continue

            setGlobalVersion "$plugin" "$version" 3<&-
        done 3< "$ASDF_GLOBALS_CONFIG_FILE"
    fi
}

validateConfiguration

STEP_COUNT=$(( $(grep -Ec '[^[:space:]]' "$ASDF_PLUGIN_CONFIG_FILE") + $(grep -Ec '[^[:space:]]' "$ASDF_VERSIONS_CONFIG_FILE") ))

if [ -f "${ASDF_GLOBALS_CONFIG_FILE}" ]; then
    STEP_COUNT=$(( STEP_COUNT + $(grep -Ec '[^[:space:]]' "$ASDF_GLOBALS_CONFIG_FILE") ))
fi

installPlugins

installVersions

setGlobals

if [ "${#FAILED_ITEMS[@]}" -gt 0 ]; then
    echo "${BRIGHT}${RED}Failed steps: ${FAILED_ITEMS[*]}${NORMAL}"
    exit 1
fi



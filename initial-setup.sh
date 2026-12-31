#!/bin/sh

#################################################################
##                                                             ##
##           DO NOT EDIT BY HAND - GENERATED FILE              ##
##                                                             ##
#################################################################

export KEYID=0x4C4A8C7E5C4575B7

export PROFILE_FILE="$HOME/.workstation-setup-config"
export GPG_AGENT_FILE="$HOME/.gnupg/gpg-agent.conf"

export LOG_INFO_OUTPUT="/dev/stderr"
export LOG_ERROR_OUTPUT="/dev/stderr"
export LOG_DEBUG_OUTPUT="/dev/stderr"
export LOG_RESULT_OUTPUT="${PWD}/.workstation-setup-log.txt"

export INSTALLATION_BASE_PATH=$HOME/opt

export REPOSITORY_NAME=workstation-setup
export REPOSITORY=git@github.com:palankai/$REPOSITORY_NAME.git
export REPOSITORY_PATH=$INSTALLATION_BASE_PATH/$REPOSITORY_NAME

export WORKSTATION_INSTALLATION_PATH=$INSTALLATION_BASE_PATH/$REPOSITORY_NAME

set -e

# Functions for every system; _setup_macos.sh and _setup_ubuntu.sh hold the others.

# The machine config; the arguments are the profiles to choose from
function ensure_local_file {
    log_info "Ensure local profile file"
    touch $PROFILE_FILE
    source $PROFILE_FILE

    # SELECT workstation profile
    if ! test_line_exists $PROFILE_FILE "WORKSTATION="; then
        local WORKSTATION=$(menu "Select installation profile" "$@" quit)
        if [[ -z $WORKSTATION || $WORKSTATION == "quit" ]]; then
            echo "bye"
            exit 1
        fi
        echo "export WORKSTATION=$WORKSTATION" >> $PROFILE_FILE
        echo "Selected profile: $WORKSTATION"
    fi
    log_info "Ensure ARCH in local profile"
    ensure_line $PROFILE_FILE "ARCH=" "export ARCH=$(uname -m)"

    # STORE System Python Path
    ensure_line $PROFILE_FILE "SYSTEM_PYTHON=" "export SYSTEM_PYTHON=/usr/bin/python3"
    ensure_line $PROFILE_FILE "SYSTEM_PIP=" "export SYSTEM_PIP=/usr/bin/pip3"
    ensure_line $PROFILE_FILE "SYSTEM_PYTHON_INSTALL_PATH=" "export SYSTEM_PYTHON_INSTALL_PATH=$(/usr/bin/python3 -m site --user-base)/bin"
    ensure_line $PROFILE_FILE "WORKSTATION_INSTALLATION_PATH=" "export WORKSTATION_INSTALLATION_PATH=$WORKSTATION_INSTALLATION_PATH"

    # LOAD what we have
    source $PROFILE_FILE

    log_result "Env: WORKSTATION=$WORKSTATION"
    log_result "Env: WORKSTATION_INSTALLATION_PATH=$WORKSTATION_INSTALLATION_PATH"
    log_result "Env: ARCH=$ARCH"
    log_result "Env: SYSTEM_PYTHON=$SYSTEM_PYTHON"
    log_result "Env: SYSTEM_PIP=$SYSTEM_PIP"
    log_result "Env: SYSTEM_PYTHON_INSTALL_PATH=$SYSTEM_PYTHON_INSTALL_PATH"
}

# ws needs uv. Its own installer everywhere, so `uv self update` works (workstation-manager runs it)
function ensure_uv {
    if is_installed uv || [ -x "$HOME/.local/bin/uv" ]; then
        log_result "uv: nochange"
        return 0
    fi
    log_info "Installing uv"
    curl -LsSf https://astral.sh/uv/install.sh | sh
    log_result "uv: installed"
}

function ensure_workstation_repository {
    mkdir -p $INSTALLATION_BASE_PATH
    ensure_repository $REPOSITORY $WORKSTATION_INSTALLATION_PATH
    # To test a branch: WORKSTATION_BRANCH=<branch> before the setup command
    if [ -n "$WORKSTATION_BRANCH" ]; then
        (cd $WORKSTATION_INSTALLATION_PATH; git switch $WORKSTATION_BRANCH)
        log_result "Repository branch: $WORKSTATION_BRANCH"
    fi
}

function ensure_repository {
    local url=$1
    local repo_path=$2

    # Not just the folder: an interrupted setup can leave it empty
    if [ ! -e $repo_path/.git ] ; then
        log_info "Cloning $url into $repo_path..."
        git clone --recurse-submodules -j8 $url $repo_path
        log_result "Repository $url cloned into $repo_path"
    else
        log_info "Updating $url..."
        (cd $repo_path; git pull)
        log_result "Repository $url ($repo_path) updated"
    fi

    log_info "$url Updating submodules..."
    init_submodules $repo_path
    log_result "$url submodules: Updated"
}
export -f ensure_repository

function clone_repository {
    local url=$1
    local repo_path=$2
    local branch=$3

    if [ ! -d $repo_path ] ; then
        log_info "Cloning $url into $repo_path..."
        git clone $url $repo_path
        if [[ -n "$branch" ]]; then
            (cd $repo_path; git checkout $branch)
        fi
        log_result "Repository $url cloned into $repo_path"
    else
        log_info "Updating $url..."
        if [[ -n "$branch" ]]; then
            (cd $repo_path; git checkout $branch)
        fi
        (cd $repo_path; git pull)
        log_result "Repository $url ($repo_path) updated"
    fi
}

function init_submodules {
    local repo_path=${1:-.}
    (cd $repo_path; git submodule update --init --recursive)
    (cd $repo_path; git submodule foreach git checkout master)
    (cd $repo_path; git submodule foreach git pull)
}
export -f init_submodules

function menu {
    PS3="$1: "
    local opts="${@:2}"
    local profile

    select profile in ${opts[@]};
    do
        if [[ ! -z "$profile" && $opts == *"$profile"* ]]; then
            echo $profile
            return 0
        else
            echo "Incorrect selection" >&2
        fi
    done
}
export -f menu

function ensure_line {
    local filename=$1
    local linetest=$2
    local line=$3

    if ! test_line_exists $filename $linetest; then
        # A last line without a line end would get this one glued to it
        if [ -s $filename ] && [ -n "$(tail -c 1 $filename)" ]; then
            echo >> $filename
        fi
        echo $line >> $filename
    fi
}
export -f ensure_line

function test_line_exists {
    local fn=$1
    local name=$2
    local res
    local ret

    if test ! -f $fn ; then
        return 1
    fi
    set +e
    res=$(cat $fn | grep "$name" )
    ret=$?
    set -e
    return $ret
}
export -f test_line_exists

function is_installed {
    local program=$1
    local res
    local ret

    set +e
    res=$(which $program)
    ret=$?
    set -e
    return $ret
}
export -f is_installed

function pip_install {
    local package=$1
    if ! is_pip_installed $package; then
        log_info "Installing $package"
        $SYSTEM_PIP install $package
        log_result "$package: installed"
    else
        log_result "$package: nochange"
    fi
}
export -f pip_install

function is_pip_installed {
    local package=$1
    local ret
    local version
    set +e
    version=$($SYSTEM_PIP freeze | grep $package)
    ret=$?
    set -e
    return $ret
}
export -f is_pip_installed

function log_info {
    echo "$1" >> $LOG_INFO_OUTPUT
}
export -f log_info

function log_step {
    echo " [*] $1" >> $LOG_INFO_OUTPUT
}
export -f log_step


function log_br {
    echo "" >> $LOG_INFO_OUTPUT
}
export -f log_br

function log_result {
    echo "$(date '+%Y-%m-%d %H:%M') - $0: $1" >> $LOG_RESULT_OUTPUT
    echo "$1" >> $LOG_INFO_OUTPUT
}
export -f log_result

function log_warn {
    echo "$(date '+%Y-%m-%d %H:%M') - $0 [[WARN]] : $1" >> $LOG_RESULT_OUTPUT
    echo " [!] $1" >> $LOG_ERROR_OUTPUT
}
export -f log_warn


_insert_line_after() {
  local file="$1" line_number="$2" line="$3"
  if [[ -L $file ]]; then
    echo "refusing to edit symlink: $file -> $(readlink "$file")" >&2
    return 1
  fi
  local tmp
  tmp="$(mktemp)" || return 1
  awk -v n="$line_number" -v line="$line" '
    BEGIN   { if (n == 0) print line }
            { print }
    NR == n { print line }
    END     { if (n == -1) print line }
  ' "$file" > "$tmp" && cat "$tmp" > "$file"
  rm -f "$tmp"
}

export -f _insert_line_after


# Ubuntu: packages from their maker's own apt repository. It's set up with the first install, in one sudo;
# after that `ws update`'s apt upgrade keeps them current.
# The list and keyring names are the maker's: some packages write those files themselves too.
# Usage: apt_install_from <list name> <keyring name> <key url> "<url> <suite> <component>" <package>...
function apt_install_from {
    local package missing=
    for package in "${@:5}"; do
        if ! dpkg-query -W -f '${Status}' $package 2>/dev/null | grep -q '^install ok installed$'; then missing=1; fi
    done
    if [ -z "$missing" ]; then
        echo "Already installed: ${*:5}"
        return 0
    fi
    sudo bash -c '
        set -eo pipefail
        list=/etc/apt/sources.list.d/$1.list
        keyring=/usr/share/keyrings/$2
        key=$(mktemp)
        curl -fsSL "$3" -o $key
        # apt wants .gpg files binary, .asc ones as text
        if [[ $keyring == *.gpg ]] && grep -q "BEGIN PGP" $key; then gpg --dearmor --yes --output $keyring $key; else cp $key $keyring; fi
        chmod 644 $keyring
        rm $key
        echo "deb [arch=$(dpkg --print-architecture) signed-by=$keyring] $4" > $list
        apt-get update
        apt-get install -y "${@:5}"
    ' apt "$@"
}
export -f apt_install_from

# The tag of a GitHub repository's latest release, such as v1.2.3: github_latest <owner>/<name>
function github_latest {
    local url
    url=$(curl -fsSL -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest")
    if [[ "$url" != */releases/tag/* ]]; then
        echo "No release found for $1: $url" >&2
        return 1
    fi
    echo "${url##*/releases/tag/}"
}
export -f github_latest

# Ubuntu: for what needs pcscd (the YubiKey tools). It holds the card reader, so GPG has to go through it too,
# or it no longer finds the YubiKey.
function gpg_through_pcscd {
    local conf=$HOME/.gnupg/scdaemon.conf
    if ! grep -qsx disable-ccid $conf; then
        mkdir -p -m 700 $HOME/.gnupg
        ensure_line $conf disable-ccid disable-ccid
        gpgconf --kill scdaemon
        # It couldn't get the reader while GPG had it, and doesn't try again by itself
        sudo systemctl restart pcscd
    fi
}
export -f gpg_through_pcscd

# An application's own zshrc lines: link its `zshrc` file where dotfiles/zshrc sources it.
# Call from a run step; call unlink_zshrc_snippet from its uninstall step.
ZSHRC_SNIPPETS="$HOME/.config/zsh/zshrc.d"

function link_zshrc_snippet() {
  mkdir -p "$ZSHRC_SNIPPETS"
  ln -sfn "$APP_DIR/zshrc" "$ZSHRC_SNIPPETS/$APP_ID.zsh"
}
export -f link_zshrc_snippet

function unlink_zshrc_snippet() {
  local link="$ZSHRC_SNIPPETS/$APP_ID.zsh"
  if [ -L "$link" ]; then rm "$link"; fi
}
export -f unlink_zshrc_snippet

function ensure_zprofile_source() {
  local file="${1:-$HOME/.zprofile}"
  local line='source $WORKSTATION_INSTALLATION_PATH/dotfiles/zprofile'
  touch "$file"
  grep -qxF -- "$line" "$file" || _insert_line_after "$file" -1 "$line"
}
export -f ensure_zprofile_source

function ensure_zlogin_source() {
  local file="${1:-$HOME/.zlogin}"
  local line='source $WORKSTATION_INSTALLATION_PATH/dotfiles/zlogin'
  touch "$file"
  grep -qxF -- "$line" "$file" || _insert_line_after "$file" -1 "$line"
}
export -f ensure_zlogin_source



function ensure_zshrc_source() {
  local file="${1:-$HOME/.zshrc}"
  local line='source $WORKSTATION_INSTALLATION_PATH/dotfiles/zshrc'

  touch "$file"
  grep -qxF -- "$line" "$file" || _insert_line_after "$file" -1 "$line"
}

export -f ensure_zshrc_source


function ensure_zshenv_source() {
  local file="${1:-$HOME/.zshenv}"
  local config_line='source ~/.workstation-setup-config'
  local zshenv_line='source $WORKSTATION_INSTALLATION_PATH/dotfiles/zshenv'

  touch "$file"

  local first_config last_zshenv
  first_config="$(grep -nxF -- "$config_line" "$file" | head -n1 | cut -d: -f1)"
  last_zshenv="$(grep -nxF -- "$zshenv_line" "$file" | tail -n1 | cut -d: -f1)"

  if [[ -n $last_zshenv ]]; then
    if [[ -z $first_config || $first_config -gt $last_zshenv ]]; then
      _insert_line_after "$file" 0 "$config_line"
    fi
  elif [[ -n $first_config ]]; then
    _insert_line_after "$file" -1 "$zshenv_line"
  else
    _insert_line_after "$file" 0 "$config_line"
    _insert_line_after "$file" -1 "$zshenv_line"
  fi
}

export -f ensure_zshenv_source


# function run_steps {
#     filter=${STEP_FILTER:-*}
#     log_step "Running steps: '${filter}'"
#     for step in steps/$filter; do
#         for action in $step/*; do
#             if [ -f $action/prerun.sh ]
#             then
#                 log_step "Running prestep script: $action/prerun.sh"
#                 (cd $action && sh ./prerun.sh)
#             fi
#             if [ -f $action/requirements.txt ]
#             then
#                 log_step "Install python requirements $action/requirements.txt"
#                 (cd $action && $SYSTEM_PIP install -r requirements.txt)
#             fi
#             if [ -f $action/Brewfile ]
#             then
#                 log_step "Install Brew requirements $action/Brewfile"
#                 (cd $action && brew bundle --no-lock)
#             fi
#             if [ -f $action/run.sh ]
#             then
#                 log_step "Running step script: $action/run.sh"
#                 (cd $action && sh ./run.sh)
#             fi
#         done
#     done
# }
# export -f run_steps

# function list_steps {
#     for step in steps/*; do
#         for action in $step/*; do
#             if [ -f $action/run.sh ]
#             then

#                 echo "$action/run.sh"
#             fi
#         done

#     done
# }

NC='\033[0m' # No Color

STAGE_DIR="stages"

# Reset
Color_Off='\033[0m'       # Text Reset

# Regular Colors
Black='\033[0;30m'        # Black
Red='\033[0;31m'          # Red
Green='\033[0;32m'        # Green
Yellow='\033[0;33m'       # Yellow
Blue='\033[0;34m'         # Blue
Purple='\033[0;35m'       # Purple
Cyan='\033[0;36m'         # Cyan
White='\033[0;37m'        # White

# Bold
BBlack='\033[1;30m'       # Black
BRed='\033[1;31m'         # Red
BGreen='\033[1;32m'       # Green
BYellow='\033[1;33m'      # Yellow
BBlue='\033[1;34m'        # Blue
BPurple='\033[1;35m'      # Purple
BCyan='\033[1;36m'        # Cyan
BWhite='\033[1;37m'       # White

# Underline
UBlack='\033[4;30m'       # Black
URed='\033[4;31m'         # Red
UGreen='\033[4;32m'       # Green
UYellow='\033[4;33m'      # Yellow
UBlue='\033[4;34m'        # Blue
UPurple='\033[4;35m'      # Purple
UCyan='\033[4;36m'        # Cyan
UWhite='\033[4;37m'       # White

# Background
On_Black='\033[40m'       # Black
On_Red='\033[41m'         # Red
On_Green='\033[42m'       # Green
On_Yellow='\033[43m'      # Yellow
On_Blue='\033[44m'        # Blue
On_Purple='\033[45m'      # Purple
On_Cyan='\033[46m'        # Cyan
On_White='\033[47m'       # White

# High Intensity
IBlack='\033[0;90m'       # Black
IRed='\033[0;91m'         # Red
IGreen='\033[0;92m'       # Green
IYellow='\033[0;93m'      # Yellow
IBlue='\033[0;94m'        # Blue
IPurple='\033[0;95m'      # Purple
ICyan='\033[0;96m'        # Cyan
IWhite='\033[0;97m'       # White

# Bold High Intensity
BIBlack='\033[1;90m'      # Black
BIRed='\033[1;91m'        # Red
BIGreen='\033[1;92m'      # Green
BIYellow='\033[1;93m'     # Yellow
BIBlue='\033[1;94m'       # Blue
BIPurple='\033[1;95m'     # Purple
BICyan='\033[1;96m'       # Cyan
BIWhite='\033[1;97m'      # White

# High Intensity backgrounds
On_IBlack='\033[0;100m'   # Black
On_IRed='\033[0;101m'     # Red
On_IGreen='\033[0;102m'   # Green
On_IYellow='\033[0;103m'  # Yellow
On_IBlue='\033[0;104m'    # Blue
On_IPurple='\033[0;105m'  # Purple
On_ICyan='\033[0;106m'    # Cyan
On_IWhite='\033[0;107m'   # White


function run_stages {
    pushd $STAGE_DIR > /dev/null
    stages=$(ls -d */)
    for stage in $stages; do
        log_info " ${BIWhite}-${NC} ${BICyan}$stage${NC}"
        pushd $stage > /dev/null
        run_stage $stage
        popd > /dev/null
    done
    popd > /dev/null
}

export -f run_stages

function run_stage {
    stage=$1
    substages=$(ls -d */ 2>/dev/null || true)
    if [ -z "$substages" ]; then
        log_info "     ${IYellow}No sub stages found$NC"
        return 0
    fi
    for substage in $substages; do
        log_info "   ${BIWhite}-${NC} ${BICyan}$substage${NC}"
        pushd $substage > /dev/null
        run_substage $substage
        popd > /dev/null
    done
}

function run_substage {
    substage=$1
    for i in $(seq -f "%02g" 0 99); do
        if [ -f "${i}-Brewfile" ]; then
            log_info "     ${BIWhite}-${NC} ${BIPurple}${i}-Brewfile${NC}"
            brew bundle -q --file ${i}-Brewfile --no-lock
        fi
        if [ -f "${i}-requirements.txt" ]; then
            log_info "     ${BIWhite}-${NC} ${BIPurple}${i}-requirements.txt${NC}"
            $SYSTEM_PIP install -r ${i}-requirements.txt
        fi
        if [ -f "${i}-run.sh" ]; then
            log_info "     ${BIWhite}-${NC} ${BIPurple}${i}-run.sh${NC}"
            sh ${i}-run.sh
        fi
    done
}

# macOS only: the first setup and Homebrew. Shared functions are in _setup_functions.sh.

function initial_setup {
    log_info "Initialisation"
    ensure_xcode
    ensure_rosetta
    ensure_local_file personal freetrade
    ensure_brew_home
    ensure_essentials
    ensure_uv
    ensure_gpg
    ensure_workstation_repository

    # sh $WORKSTATION_INSTALLATION_PATH/setup.d/0*.sh
    ensure_prerequisites

    restart_gpg
    next_step_instructions
}

function ensure_brew_home {
    log_info "Ensure BREW_HOME in local profile"
    # STORE Brew Home
    if ! test_line_exists $PROFILE_FILE "BREW_HOME="; then
        if [ $(uname -m) = "x86_64" ]; then
            echo "export BREW_HOME=/usr/local" >> $PROFILE_FILE
        else
            echo "export BREW_HOME=/opt/homebrew" >> $PROFILE_FILE
        fi
    fi

    source $PROFILE_FILE
    log_result "Env: BREW_HOME=$BREW_HOME"
}

function ensure_essentials {
    log_info "Installing essentials..."
    if ! is_installed brew; then
        log_info "Installing: brew..."
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        log_result "Brew installed"
    else
        log_info "Updating: brew..."
        brew update
        brew upgrade
        log_result "Brew updated"
    fi
    eval "$($BREW_HOME/bin/brew shellenv)"
    log_info "Homebrew paths setup in this environment"
    mkdir -p $HOME/opt/bin

    brew_install mas
    brew_install git
    # brew_install nvm
    # brew_install "rustup-init"
    # rustup-init --no-modify-path -y
}

function ensure_xcode {
    if type xcode-select >&- && xpath=$( xcode-select --print-path ) && test -d "${xpath}" && test -x "${xpath}" ; then
        log_result "xcode-selected: installed"
    else
        log_info "Installing xcode-select"
        set +e
        xcode-select --install
        set -e
        sleep 3
        read -p "Press [Enter] once the xcode installation is finished..."
        log_result "xcode-selected: installed"
    fi
}

function ensure_rosetta {
    sudo softwareupdate --install-rosetta
}

function ensure_gpg {
    if ! is_installed gpg; then
        brew install gnupg
    fi
    if ! is_installed pinentry-mac; then
        brew install pinentry-mac
    fi
    gpg -k
    mkdir -p ~/.gnupg/
    ensure_line $HOME/.gnupg/gpg-agent.conf pinentry-program "pinentry-program /opt/homebrew/bin/pinentry-mac"

    restart_gpg
    log_result "Initial GPG Setup complete"
}

function next_step_instructions {
    log_br
    log_result "Initial setup completed"
    log_info "Next Steps:"
    log_br
    log_info "$WORKSTATION_INSTALLATION_PATH/bin/ws update"
}

function restart_gpg {
    log_info "Restarting GPG..."
    killall gpg-agent || true
    gpg-agent --daemon --homedir $HOME/.gnupg
    export SSH_AUTH_SOCK=$HOME/.gnupg/S.gpg-agent.ssh
    log_result "GPG restarted"
}
export -f restart_gpg

function ensure_prerequisites {
    log_step "Installing prerequisites (steps/0*)"
    # STEP_FILTER="0*" run_steps
    sh $WORKSTATION_INSTALLATION_PATH/prerequisites.sh
}
export -f ensure_prerequisites

function brew_install {
    local package=$1
    if ! is_installed $package; then
        log_info "Installing $package"
        brew install $package
        log_result "$package: installed"
    else
        log_result "$package: nochange"
    fi
}
export -f brew_install

function is_brew_installed {
    local package=$1
    local res
    res=$(brew info --days 0 $package)
    local ret=$?

    if [ "$ret" -ne "0" ]; then
        echo "Not even exists"
        return 1
    fi

    if $(echo $res | grep "Not installed"); then
        echo "Not installed found"
        return 1
    else
        echo "Not installed not found"
        return 0
    fi
}
export -f is_brew_installed

initial_setup

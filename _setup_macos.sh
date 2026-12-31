# macOS only: the first setup and Homebrew. Shared functions are in _setup_functions.sh.

function initial_setup {
    log_info "Initialisation"
    ensure_xcode
    ensure_rosetta
    ensure_local_file personal freetrade
    ensure_brew_home
    ensure_essentials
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
    # brew_install uv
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
    log_info "curl -LsSf https://astral.sh/uv/install.sh | sh"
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

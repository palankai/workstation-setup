# Ubuntu only: the first setup. Shared functions are in _setup_functions.sh.
#
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/palankai/workstation-setup/master/ubuntu-setup.sh)"
#
# To test a branch, put it in the URL and set WORKSTATION_BRANCH=<branch> before `bash`.

function initial_setup {
    log_info "Initialisation"
    ensure_ubuntu
    ensure_essentials
    ensure_uv
    ensure_local_file personal-ubuntu
    ensure_github_ssh
    ensure_workstation_repository

    log_br
    log_result "Initial setup completed: $WORKSTATION_INSTALLATION_PATH"
    if [ -f /var/run/reboot-required ]; then
        log_warn "Restart the machine to finish the upgrade"
    fi
}

# The current LTS; older versions are refused, newer ones aren't
UBUNTU_LTS=26.04

function ensure_ubuntu {
    if [ "$(id -u)" -eq 0 ]; then
        log_warn "Run this as your own user, not as root"
        exit 1
    fi
    if ! grep -qx 'ID=ubuntu' /etc/os-release 2>/dev/null; then
        log_warn "This setup is for Ubuntu"
        exit 1
    fi
    local version
    version=$(. /etc/os-release; echo $VERSION_ID)
    if [ "${version/./}" -lt "${UBUNTU_LTS/./}" ]; then
        log_warn "This is Ubuntu $version; install the latest LTS, $UBUNTU_LTS or newer"
        exit 1
    fi
}

function ensure_essentials {
    log_info "Updating the package lists..."
    sudo apt-get update
    ensure_universe
    log_info "Upgrading the installed packages..."
    sudo apt-get upgrade -y --with-new-pkgs   # new packages too, for new kernels
    log_info "Installing essentials..."
    sudo apt-get install -y ca-certificates curl git gnupg openssh-client pinentry-curses python3 scdaemon
    mkdir -p $HOME/opt/bin
    log_result "Essentials installed"
}

# Ubuntu's community packages (wl-clipboard for example); usually on, but not on every install
function ensure_universe {
    if apt-cache policy | grep "c=universe" > /dev/null; then
        log_result "apt universe: nochange"
        return 0
    fi
    sudo apt-get install -y software-properties-common
    sudo add-apt-repository -y universe
    sudo apt-get update
    log_result "apt universe: enabled"
}

function ensure_uv {
    if is_installed uv || [ -x "$HOME/.local/bin/uv" ]; then
        log_result "uv: nochange"
        return 0
    fi
    log_info "Installing uv"
    curl -LsSf https://astral.sh/uv/install.sh | sh
    log_result "uv: installed"
}

# Cloning needs an SSH key GitHub accepts: one already on this machine, or the YubiKey's
function ensure_github_ssh {
    if github_accepts_ssh; then
        log_result "GitHub SSH: works"
        return 0
    fi
    log_info "Using the YubiKey for SSH"
    mkdir -p $HOME/.gnupg
    chmod 700 $HOME/.gnupg
    ensure_line $HOME/.gnupg/gpg-agent.conf enable-ssh-support enable-ssh-support
    if systemctl is-active --quiet pcscd.socket || systemctl is-active --quiet pcscd.service; then
        # pcscd holds the card reader, so GPG must go through it
        ensure_line $HOME/.gnupg/scdaemon.conf disable-ccid disable-ccid
    fi
    restart_gpg
    if ! gpg --card-status > /dev/null; then
        log_warn "GPG can't read the YubiKey; is it inserted?"
        exit 1
    fi
    if ! github_accepts_ssh; then
        log_warn "GitHub doesn't accept the YubiKey's SSH key"
        exit 1
    fi
    log_result "GitHub SSH: works with the YubiKey"
}

function github_accepts_ssh {
    # GitHub closes the connection with status 1 even when it accepts the key
    local answer
    answer=$(ssh -o StrictHostKeyChecking=accept-new -T git@github.com 2>&1 || true)
    [[ "$answer" == *"successfully authenticated"* ]]
}

function restart_gpg {
    log_info "Restarting GPG..."
    gpgconf --kill all
    gpgconf --launch gpg-agent
    export GPG_TTY=$(tty)
    export SSH_AUTH_SOCK=$(gpgconf --list-dirs agent-ssh-socket)
    # The agent asks for the PIN in this terminal
    gpg-connect-agent updatestartuptty /bye > /dev/null
    log_result "GPG restarted"
}
export -f restart_gpg

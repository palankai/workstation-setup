# Ubuntu only: the first setup. Shared functions are in _setup_functions.sh.
#
#   bash -c "$(wget -qO- https://raw.githubusercontent.com/palankai/workstation-setup/master/ubuntu-setup.sh)"
#
# To test a branch, put it in the URL and set WORKSTATION_BRANCH=<branch> before `bash`.

function initial_setup {
    log_info "Initialisation"
    ensure_ubuntu
    ensure_essentials
    ensure_zsh
    ensure_uv
    ensure_local_file personal-ubuntu
    ensure_github_ssh
    ensure_workstation_repository
    ensure_settings
    ensure_gpg_key
    ensure_sudo_yubikey

    log_br
    log_result "Initial setup completed: $WORKSTATION_INSTALLATION_PATH"
    log_info "Next: $WORKSTATION_INSTALLATION_PATH/bin/ws update, then log out and in again"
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
    sudo apt-get install -y ca-certificates curl git gnupg libpam-u2f openssh-client pamu2fcfg pinentry-curses pinentry-gnome3 python3 scdaemon zsh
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

# Ubuntu starts with bash. The zsh application links the settings, so `ws update` comes before the next login.
function ensure_zsh {
    local zsh=$(command -v zsh)
    if [ "$(getent passwd $(id -un) | cut -d: -f7)" = "$zsh" ]; then
        log_result "Default shell: nochange"
        return 0
    fi
    sudo chsh -s $zsh $(id -un)
    log_result "Default shell: zsh, from the next login"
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

# Git, SSH and GPG settings: the profile's own, and the shared ones
function ensure_settings {
    source $PROFILE_FILE
    local dotfiles=$WORKSTATION_INSTALLATION_PATH/dotfiles
    local private=$WORKSTATION_INSTALLATION_PATH/sensitive/targets/$WORKSTATION/dotfiles
    mkdir -p $HOME/.ssh $HOME/.gnupg
    chmod 700 $HOME/.ssh $HOME/.gnupg
    link_setting $private/ssh_config $HOME/.ssh/config
    link_setting $private/gitconfig $HOME/.gitconfig
    link_setting $dotfiles/gitignore_global $HOME/.gitignore_global
    link_setting $dotfiles/gnupg/gpg.conf $HOME/.gnupg/gpg.conf
    link_setting $dotfiles/gnupg/gpg-agent.ubuntu.conf $HOME/.gnupg/gpg-agent.conf
    gpgconf --reload gpg-agent
}

# Keeps a file that isn't a link as <name>.before-setup
function link_setting {
    local source=$1
    local target=$2
    if [ ! -f $source ]; then
        log_warn "No such setting: $source"
        exit 1
    fi
    if [ "$(readlink $target)" = "$source" ]; then
        log_result "$target: nochange"
        return 0
    fi
    if [ -e $target ] && [ ! -L $target ]; then
        mv --backup=numbered $target $target.before-setup
        log_info "$target: kept as $target.before-setup"
    fi
    ln -sfn $source $target
    log_result "$target: linked"
}

# The public key; the private one stays on the YubiKey. Commits are signed with it.
function ensure_gpg_key {
    gpg --batch --quiet --import $WORKSTATION_INSTALLATION_PATH/sensitive/files/gpg/public_key.asc
    local fingerprint
    fingerprint=$(gpg --batch --with-colons --fingerprint $KEYID | awk -F: '$1 == "fpr" { print $10; exit }')
    echo "$fingerprint:6:" | gpg --batch --quiet --import-ownertrust   # 6: my own key
    # GPG notes which card holds the private key
    if gpg --card-status > /dev/null 2>&1; then
        log_result "GPG key: ready, on the YubiKey"
    else
        log_warn "GPG can't read the YubiKey: insert it and run gpg --card-status before signing"
    fi
}

# sudo: a touch of the YubiKey instead of the password; without the YubiKey, the password as before.
# Nothing is stored on the YubiKey: the credential isn't a resident one (never add -r), it's in the file.
# The file is root's, so a program running as me can't add its own key.
function ensure_sudo_yubikey {
    local mappings=/etc/u2f_mappings
    local origin=pam://workstation   # fixed, so the credential survives a new host name
    local user=$(id -un)
    local credential
    if grep -qs "^$user:" $mappings; then
        log_result "sudo with the YubiKey: nochange"
    else
        log_info "sudo with the YubiKey: touch it when it blinks (it can ask for its FIDO PIN first)"
        if ! credential=$(pamu2fcfg -u $user -o $origin -i $origin) || [[ "$credential" != "$user:"* ]]; then
            log_warn "sudo with the YubiKey: not set up, sudo keeps asking for the password"
            return 0
        fi
        echo "$credential" | sudo tee -a $mappings > /dev/null
        sudo chmod 644 $mappings
        log_result "sudo with the YubiKey: registered in $mappings"
    fi
    local service
    for service in sudo sudo-i; do
        if ! grep -q pam_u2f.so /etc/pam.d/$service; then
            sudo sed -i "/^@include common-auth/i auth sufficient pam_u2f.so authfile=$mappings origin=$origin appid=$origin cue" /etc/pam.d/$service
            log_result "/etc/pam.d/$service: accepts the YubiKey"
        fi
    done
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

# Secretless Idempotent macOS and Ubuntu setup

Yet another migration from my previous setup.
It seems Ansible isn't a viable option anymore.

This repository contains my macOS and Ubuntu configuration.
Most of the steps are automated. The script might ask for the sudo password.
There are some manual steps after the installation.
The goal is not to fully automate but ensure the smoothest possible start on a new installation.

It also helps me to keep more or less the same environment both on my personal and work machine, which helps me to reduce the context switching.

I don't recommend using it as it is. Get inspired, copy part of it.

This repository is kept up-to-date with my current needs; it includes workarounds. I update them if necessary when I find an obstacle.

The repository doesn't contain any secrets.

## Full setup steps

### 0. Insert Yubikey

### 1. Initialise the machine

Idempotent, but needed only once.

#### macOS

Download and execute the `initial-setup.sh` file.

Simplified install:
```
sh -c "$(curl -H 'Cache-Control: no-cache, no-store' -sSL https://raw.githubusercontent.com/palankai/workstation-setup/master/initial-setup.sh)"
```

That script does the following:
- Environment setup, so my machine setups can be slightly different
- Install requirements: homebrew and GPG
- sets up GPG & ssh
- Clones the repository

Then install uv, which `ws` needs, and the applications:
```
curl -LsSf https://astral.sh/uv/install.sh | sh
~/opt/workstation-setup/bin/ws update
```

#### Ubuntu

Needs the latest LTS (26.04) or newer. Safe to run again if it stops halfway.

```
bash -c "$(wget -qO- https://raw.githubusercontent.com/palankai/workstation-setup/master/ubuntu-setup.sh)"
```

It uses `wget` because a new Ubuntu has no `curl`; the script installs that.

Experimental: to test the setup from a new branch before it's merged, push the branch and put its name in both places
instead of `<branch>`. (Ubuntu support was developed this way, on `ubuntu-support`, since merged into `master`.)
```
WORKSTATION_BRANCH=<branch> bash -c "$(wget -qO- https://raw.githubusercontent.com/palankai/workstation-setup/<branch>/ubuntu-setup.sh)"
```

That script does the following:
- Updates the system's packages
- Installs git, GPG, zsh and uv, and makes zsh the default shell
- Asks for the profile and writes the machine's config
- Uses the YubiKey's SSH key for GitHub, unless GitHub already accepts another one
- Clones the repository
- Links the Git, SSH and GPG settings, and imports the GPG public key
- Lets `sudo` and a locked screen accept a touch of the YubiKey instead of the password; logging in still needs the
  password. Nothing is stored on the YubiKey. Take it along when you leave: anyone can touch it.

Then install the applications:
```
~/opt/workstation-setup/bin/ws update
```

Log out and in again afterwards, to get zsh.

Both setup scripts are generated: edit the `_*.sh` files and run `make`.

### 2. Update the machine

This can and should be repeated frequently

```
~/opt/workstation-setup/bin/ws update
```

`ws plan` shows what it would do. More in the [manager's README](manager/README.md).

### 3. Manual steps

Most of these steps need to be done once.


### 4. Manual applications

- [Freecad Realthunder](https://github.com/realthunder/FreeCAD)
- [SuperSlicer](https://github.com/supermerill/SuperSlicer)

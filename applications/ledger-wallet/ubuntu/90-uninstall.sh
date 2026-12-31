# The app's own data in ~/.config stays
if [ -d /opt/ledger-wallet ]; then
    sudo rm -rf /opt/ledger-wallet /usr/local/share/applications/ledger-wallet.desktop /etc/udev/rules.d/20-ledger.rules
fi

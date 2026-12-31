# The models in /usr/share/ollama stay
if command -v ollama >/dev/null; then
    sudo bash -c '
        systemctl disable --now ollama 2>/dev/null
        rm -f /etc/systemd/system/ollama.service /usr/local/bin/ollama
        rm -rf /usr/local/lib/ollama
    '
fi

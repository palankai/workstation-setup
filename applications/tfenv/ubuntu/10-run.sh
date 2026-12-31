# https://github.com/tfutils/tfenv: into ~/.tfenv
if [ -d "$HOME/.tfenv/.git" ]; then
    git -C "$HOME/.tfenv" pull --quiet --ff-only
else
    git clone --quiet --depth 1 https://github.com/tfutils/tfenv.git "$HOME/.tfenv"
fi
mkdir -p "$HOME/.local/bin"
ln -sfn "$HOME/.tfenv/bin/tfenv" "$HOME/.local/bin/tfenv"
ln -sfn "$HOME/.tfenv/bin/terraform" "$HOME/.local/bin/terraform"
"$HOME/.local/bin/tfenv" install
# The first time none is chosen yet; later, `tfenv use` does
[ -f "$HOME/.tfenv/version" ] || "$HOME/.local/bin/tfenv" use latest

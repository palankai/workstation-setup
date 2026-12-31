# Removes ComfyUI; models, input, output and user stay in ~/opt/Applications/ComfyUI
dir="$HOME/opt/Applications/ComfyUI"
if [ -f "$dir/main.py" ]; then
  find "$dir" -mindepth 1 -maxdepth 1 ! -name models ! -name input ! -name output ! -name user -exec rm -rf {} +
fi

# Removes ComfyUI; models, input, output and user stay in ~/opt/src/ComfyUI
dir="$HOME/opt/src/ComfyUI"
if [ -f "$dir/main.py" ]; then
  find "$dir" -mindepth 1 -maxdepth 1 ! -name models ! -name input ! -name output ! -name user -exec rm -rf {} +
fi

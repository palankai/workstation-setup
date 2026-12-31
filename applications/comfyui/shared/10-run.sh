# ComfyUI from source, at its latest release tag, with its own virtual environment
set -eu
dir="$HOME/opt/applications/ComfyUI"
url=https://github.com/comfyanonymous/ComfyUI.git

# It used to be in ~/opt/src: move it with its models and pictures, and leave a link for what still looks there.
old="$HOME/opt/src/ComfyUI"
if [ -d "$old" ] && [ ! -L "$old" ] && [ ! -e "$dir" ]; then
  mkdir -p "$(dirname "$dir")"
  mv "$old" "$dir"
  ln -s "$dir" "$old"
  echo "Moved from $old"
fi

mkdir -p "$dir"
cd "$dir"
# A virtual environment has its path in it: after a move it's built again
if [ -d .venv ] && ! grep -qF "$dir/.venv" .venv/bin/activate; then rm -rf .venv; fi
force=""
if [ ! -d .git ]; then
  # init instead of clone: after an uninstall the folder still holds models and pictures
  git init -q
  git remote add origin "$url"
  force="-f"
fi

tag="$(git ls-remote --tags --refs --sort=-v:refname origin 'v*' | sed -n '1s|.*refs/tags/||p')"
[ -n "$tag" ] || { echo "No ComfyUI release found"; exit 1; }
if [ "$(git describe --tags --exact-match 2>/dev/null || true)" != "$tag" ]; then
  git fetch -q --depth 1 origin "refs/tags/$tag:refs/tags/$tag"
  git -c advice.detachedHead=false checkout -q $force "$tag"
fi
echo "ComfyUI $tag"

[ -x .venv/bin/python ] || uv venv --python 3.12 .venv
uv pip install --python .venv/bin/python -r requirements.txt

cat > run_krea2.sh <<SH
#!/bin/sh
exec "$dir/.venv/bin/python" "$dir/main.py" --port 8188
SH
cat > run_krea2_cpu.sh <<SH
#!/bin/sh
exec "$dir/.venv/bin/python" "$dir/main.py" --port 8188 --cpu
SH
chmod +x run_krea2.sh run_krea2_cpu.sh

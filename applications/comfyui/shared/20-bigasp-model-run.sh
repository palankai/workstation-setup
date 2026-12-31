# With the `bigasp-model` option; the finished file is left alone
set -eu
case " ${APP_OPTIONS:-} " in
  *" bigasp-model "*) ;;
  *) exit 0 ;;
esac

file="$HOME/opt/Applications/ComfyUI/models/checkpoints/bigASP_v2.safetensors"
rev=0c28e01684c6a210673dcbd70feb581df6e5b7ea
sha=6c77be501b95da35528431c224ccfb51b0ae948857431b3556db64e213cc1edf
[ -f "$file" ] && exit 0

mkdir -p "$(dirname "$file")"
curl -fsSL -C - -o "$file.part" "https://huggingface.co/fancyfeast/big-asp-v2/resolve/$rev/cuwm1gxo-complete-20241024a.safetensors"
if ! echo "$sha  $file.part" | shasum -a 256 -c - >/dev/null; then
  rm -f "$file.part"
  echo "The downloaded model has the wrong checksum"
  exit 1
fi
mv "$file.part" "$file"

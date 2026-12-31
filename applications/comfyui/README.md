---
stereotype: application
id: comfyui
name: "ComfyUI"
kind: Service
description: "ComfyUI, generate images locally with a node-based editor and an HTTP API"
tags: [ai, images, server]
dependencies: [uv-python, home-folders]
options:
  bigasp-model: "Download the bigASP v2 SDXL checkpoint (6.9 GB, adult content)"
homepage: https://github.com/comfyanonymous/ComfyUI
---

# ComfyUI

ComfyUI, generate images locally with a node-based editor and an HTTP API.

<https://github.com/comfyanonymous/ComfyUI>

## Notes

- Installed from source in `~/opt/applications/ComfyUI`, with its own Python 3.12 `.venv`. Every update moves it to the
  latest release tag. It isn't started; run `~/opt/applications/ComfyUI/run_krea2.sh`, then open <http://127.0.0.1:8188>.
- `run_krea2.sh` (GPU) and `run_krea2_cpu.sh` (CPU) are the launchers StoryChat looks for. They use full paths,
  because StoryChat finds the process to stop by them.
- Uninstalling keeps `models`, `input`, `output` and `user`.

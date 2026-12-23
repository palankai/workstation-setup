---
stereotype: application
id: ollama
name: "Ollama"
kind: Desktop App
description: "Ollama, run large language models locally"
tags: [ai, llm]
dependencies: []
homepage: https://ollama.com/
---

# Ollama

Ollama, run large language models locally.

<https://ollama.com/>

## Notes

- The app starts the server on `127.0.0.1:11434`; open it once after installing.
- Models aren't installed here: `ollama pull <name>`. They're kept in `~/.ollama`, and uninstalling leaves them.

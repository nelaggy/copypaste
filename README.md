# copypaste

Lightweight macOS utility that turns screen captures into compatible text formats for pasting.

Current behavior:
Use <kbd>cmd</kbd>+<kbd>shift</kbd>+<kbd>4</kbd> to capture content to be copied, then use <kbd>cmd</kbd>+<kbd>v</kbd> to paste the content into your target app. Currently works for 2 apps:
- Excel: attempts table-aware OCR and pastes HTML table content
- Obsidian: runs text OCR and pastes cleaned text, most useful for maths expressions, might not work well with tables
Can be a bit slow, especially for tables and large/complex content, but runs completely offline and locally (good for privacy).

## What it's about

Prompting LLMs to do things all the time is a pain - intelligence should feel intuitive. This is a small part of a larger project to make AI work in the background, understanding intent that isn't explictly stated.

## Requirements

- macOS
- at least 16GB of RAM recommended (only tested on M4 Pro with 48GB, probably slower with less RAM or older hardware)
- Xcode command line tools / Xcode build tools
- Ollama installed and running locally
- accessibility permissions for this app (requested on first launch)

## Run

1. Start Ollama (if it is not already running) with ```ollama serve``` in your terminal.
2. From the project root, run:

```bash
chmod +x run.sh
./run.sh
```

This script pulls `glm-ocr`, builds the app with `xcodebuild`, and launches the built `.app`.


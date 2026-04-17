# SnippingText

SnippingText is a lightweight macOS menu bar OCR utility inspired by TextSniper-style workflows.

## Features

- Menu bar app (no Dock icon)
- Global shortcut: `Cmd+Shift+2`
- Interactive region capture using native macOS snipping UX
- OCR via Apple's Vision framework
- Recognized text is copied directly to clipboard

## macOS Requirements

- macOS 13.0 or newer
- Screen Recording permission (requested by macOS when first used)

## Usage

1. Launch `SnippingText.app`.
2. Press `Cmd+Shift+2` (or select **Capture Text** from the menu bar icon).
3. Drag to select a screen region.
4. Paste recognized text anywhere with `Cmd+V`.

## Release Artifacts

Each GitHub tag `v*` produces:

- `SnippingText-macOS-universal.zip`
- `SnippingText-macOS-universal.zip.sha256`

The zip contains `SnippingText.app` ready to run on Apple Silicon and Intel Macs.

## Build Locally on macOS

```bash
./scripts/package_macos_app.sh
```

Output:

- `dist/SnippingText-macOS-universal.zip`

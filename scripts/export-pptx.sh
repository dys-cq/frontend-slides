#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: bash scripts/export-pptx.sh <path-to-html> [output.pptx]"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

is_windows_bash() {
  case "${OSTYPE:-}" in
    msys*|cygwin*|win32*) return 0 ;;
  esac
  if [[ -n "${MSYSTEM:-}" ]]; then
    return 0
  fi
  return 1
}

is_wsl() {
  grep -qiE '(microsoft|wsl)' /proc/version 2>/dev/null
}

to_native_path() {
  local p="$1"
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -w "$p"
  elif command -v wslpath >/dev/null 2>&1; then
    wslpath -w "$p"
  else
    printf '%s\n' "$p"
  fi
}

forward_to_powershell() {
  local input_native
  input_native="$(to_native_path "$1")"
  if [[ $# -eq 2 ]]; then
    local output_native
    output_native="$(to_native_path "$2")"
    exec powershell.exe -ExecutionPolicy Bypass -File "$(to_native_path "$SCRIPT_DIR/export-pptx.ps1")" "$input_native" "$output_native"
  else
    exec powershell.exe -ExecutionPolicy Bypass -File "$(to_native_path "$SCRIPT_DIR/export-pptx.ps1")" "$input_native"
  fi
}

if is_windows_bash; then
  forward_to_powershell "$@"
fi

if is_wsl && command -v powershell.exe >/dev/null 2>&1; then
  echo "Detected WSL. Forwarding PPTX export to the Windows PowerShell launcher for stable Chromium/PPTX generation..."
  forward_to_powershell "$@"
fi

INPUT_PATH="$1"
OUTPUT_PATH="${2:-}"

if [[ ! -f "$INPUT_PATH" ]]; then
  echo "Error: HTML file not found: $INPUT_PATH"
  exit 1
fi

SKILL_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TOOLS_DIR="$SKILL_DIR/.tools/pptx-export"
mkdir -p "$TOOLS_DIR"

if ! command -v node >/dev/null 2>&1; then
  echo "Error: Node.js is required for PPTX export. Install Node.js first: https://nodejs.org"
  exit 1
fi

if [[ ! -f "$TOOLS_DIR/package.json" ]]; then
  cat > "$TOOLS_DIR/package.json" <<'JSON'
{
  "name": "frontend-slides-pptx-export",
  "private": true,
  "version": "1.0.0",
  "type": "commonjs"
}
JSON
fi

pushd "$TOOLS_DIR" >/dev/null

if [[ ! -d node_modules/playwright || ! -d node_modules/pptxgenjs ]]; then
  echo "Installing PPTX export dependencies (playwright, pptxgenjs)..."
  npm install --silent playwright pptxgenjs
fi

if ! npx playwright install chromium >/dev/null 2>&1; then
  echo "Installing Playwright Chromium browser..."
  echo "If browser launch later fails on Linux, install the missing system libraries required by Playwright/Chromium (for example libnspr4, libnss3, and related dependencies)."
  npx playwright install chromium
fi

popd >/dev/null

node "$SCRIPT_DIR/export-pptx.js" "$INPUT_PATH" "$TOOLS_DIR" "$OUTPUT_PATH"

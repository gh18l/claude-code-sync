#!/usr/bin/env bash
set -euo pipefail

REPO="gh18l/claude-code-sync"
RAW="https://raw.githubusercontent.com/${REPO}/main/bin/claude-code-sync"
BIN_DIR="${HOME}/.local/bin"
TARGET="${BIN_DIR}/claude-code-sync"

mkdir -p "${BIN_DIR}"
curl -fsSL "${RAW}" -o "${TARGET}"
chmod +x "${TARGET}"

echo "installed: ${TARGET}"

case ":${PATH}:" in
  *":${BIN_DIR}:"*)
    echo "PATH already includes ${BIN_DIR} — you're good."
    ;;
  *)
    echo
    echo "Add this line to your ~/.zshrc or ~/.bashrc, then restart your shell:"
    echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
    ;;
esac

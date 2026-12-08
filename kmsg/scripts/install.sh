#!/usr/bin/env bash
# kmsg installer - macOS only
set -euo pipefail

INSTALL_DIR="${HOME}/.local/bin"
BIN_PATH="${INSTALL_DIR}/kmsg"
DOWNLOAD_URL="https://github.com/channprj/kmsg/releases/latest/download/kmsg-macos-universal"
FORK_REPO="https://github.com/jkf87/kmsg.git"   # send-file(파일 첨부) 포함 포크
SRC_DIR="${HOME}/.local/src/kmsg"

echo "=== kmsg installer ==="

# Check macOS
if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "ERROR: kmsg requires macOS 13+." >&2
  exit 1
fi

# Check existing installation
if command -v kmsg &>/dev/null; then
  EXISTING="$(command -v kmsg)"
  echo "kmsg already installed at: ${EXISTING}"
  kmsg --version 2>/dev/null || true
  read -rp "Reinstall? [y/N] " answer
  [[ "${answer}" =~ ^[yY]$ ]] || { echo "Aborted."; exit 0; }
fi

mkdir -p "${INSTALL_DIR}"
if command -v swift &>/dev/null; then
  # Build the fork from source (includes send-file)
  echo "Building kmsg (with send-file) from ${FORK_REPO} ..."
  if [[ -d "${SRC_DIR}/.git" ]]; then
    git -C "${SRC_DIR}" pull --ff-only
  else
    mkdir -p "$(dirname "${SRC_DIR}")"
    git clone "${FORK_REPO}" "${SRC_DIR}"
  fi
  (cd "${SRC_DIR}" && swift build -c release)
  cp "${SRC_DIR}/.build/release/kmsg" "${BIN_PATH}"
else
  # No Swift toolchain: upstream binary (no send-file)
  echo "swift not found. Downloading upstream kmsg binary (send-file NOT included)."
  echo "Install Xcode Command Line Tools (xcode-select --install) and re-run to get send-file."
  curl -fL "${DOWNLOAD_URL}" -o "${BIN_PATH}"
fi
chmod +x "${BIN_PATH}"

# PATH check
if ! echo "${PATH}" | tr ':' '\n' | grep -qx "${INSTALL_DIR}"; then
  SHELL_RC="${HOME}/.zshrc"
  echo "export PATH=\"\${HOME}/.local/bin:\${PATH}\"" >> "${SHELL_RC}"
  echo "Added ${INSTALL_DIR} to PATH in ${SHELL_RC}"
  echo "Run: source ${SHELL_RC}"
fi

# Verify
echo ""
"${BIN_PATH}" --version 2>/dev/null && echo "Installation complete." || echo "Installed but version check failed. Run: kmsg status"
echo ""
echo "Next: Grant Accessibility permission in System Settings > Privacy & Security > Accessibility"

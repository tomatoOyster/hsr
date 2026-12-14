#!/usr/bin/env bash
# Build and install hsr locally inside Termux.
#
# This is a convenience script, not the official termux-packages recipe.
# In Termux, PREFIX is already set to $PREFIX (/data/data/com.termux/files/usr),
# so the binary is installed into the same bin directory as pkg-managed tools.
#
# Usage:
#   bash termux/build.sh
#
# Requirements:
#   pkg install clang

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
CXX="${CXX:-clang++}"
PREFIX="${PREFIX:-/usr/local}"
BINDIR="${PREFIX}/bin"

if ! command -v "${CXX}" >/dev/null 2>&1; then
    echo "error: ${CXX} not found. Run: pkg install clang" >&2
    exit 1
fi

cd "${ROOT_DIR}"

echo "==> compiling hsr with ${CXX}"
"${CXX}" -O2 -std=c++11 -Wall -Wextra -pedantic -pthread -o hsr hsr.cpp

echo "==> installing to ${BINDIR}/hsr"
mkdir -p "${BINDIR}"
install -m 755 hsr "${BINDIR}/hsr"

echo "==> done. run: hsr"

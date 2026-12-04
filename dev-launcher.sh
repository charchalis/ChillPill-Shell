#!/bin/bash

set -e

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$HOME/.cache/chillpill-shell"
mkdir -p "$HOME/.config/chillpill-shell"

export QML_IMPORT_PATH="$ROOT/build-dev:$ROOT/qml:$QML_IMPORT_PATH"
export QT_QML_IMPORT_PATH="$ROOT/build-dev:$QT_QML_IMPORT_PATH"
export QML2_IMPORT_PATH="$ROOT/build-dev:$QML2_IMPORT_PATH"
export LD_LIBRARY_PATH="$ROOT/build-dev:$LD_LIBRARY_PATH"

exec qs -p "$ROOT/qml"

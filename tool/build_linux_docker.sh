#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd "$(dirname "$0")/.." && pwd)"
flutter_bin="$(command -v flutter)"
flutter_sdk="$(cd "$(dirname "$(readlink -f "$flutter_bin")")/.." && pwd)"
mkdir -p "$project_dir/dist"
docker run --rm \
  -e OUTPUT_UID="$(id -u)" -e OUTPUT_GID="$(id -g)" \
  -v "$flutter_sdk:/opt/flutter" \
  -v "$project_dir:/source:ro" -v "$project_dir/dist:/output" \
  ubuntu:24.04 bash -c '
    set -euo pipefail
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq clang cmake ninja-build pkg-config libgtk-3-dev libstdc++-12-dev curl git unzip xz-utils ca-certificates
    mkdir -p /work /tmp/flutter-home
    chown "$OUTPUT_UID:$OUTPUT_GID" /work /tmp/flutter-home
    tar -C /source --exclude=./build --exclude=./.dart_tool --exclude=./.git --exclude=./dist -cf - . | tar -C /work -xf -
    chown -R "$OUTPUT_UID:$OUTPUT_GID" /work
    cd /work
    export PATH="/opt/flutter/bin:$PATH"
    export HOME=/tmp/flutter-home
    setpriv --reuid="$OUTPUT_UID" --regid="$OUTPUT_GID" --clear-groups flutter pub get
    setpriv --reuid="$OUTPUT_UID" --regid="$OUTPUT_GID" --clear-groups flutter build linux --release
    tar -C build/linux/x64/release/bundle -czf /output/previsao-tempo-linux-x64.tar.gz .
    chown "$OUTPUT_UID:$OUTPUT_GID" /output/previsao-tempo-linux-x64.tar.gz
  '

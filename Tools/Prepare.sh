#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
unset IPHONEOS_DEPLOYMENT_TARGET
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
xcrun --sdk macosx swiftc Flylo/LogoSource.swift Tools/Prepare.swift -o "$tmp/prepare"
"$tmp/prepare" "$PWD/Flylo"

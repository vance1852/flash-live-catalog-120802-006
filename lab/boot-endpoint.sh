#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p out
case "${1:-}" in
    boot-clean|boot-incomplete) ;;
    *) exit 2 ;;
esac
iverilog -g2005 -s boot_endpoint_tb -o out/boot.vvp lab/flash_model.v lab/boot_endpoint_tb.v
vvp out/boot.vvp "+boot_image=captures/$1.hex"

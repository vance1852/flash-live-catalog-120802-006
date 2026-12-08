#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p out
iverilog -g2005 -s flash_endpoint_tb -o out/flash-endpoint.vvp lab/flash_model.v lab/flash_endpoint_tb.v
case "${1:-}" in
    wait) vvp out/flash-endpoint.vvp ;;
    suspend) vvp out/flash-endpoint.vvp +suspend ;;
    *) exit 2 ;;
esac


#!/bin/bash

cd "$(dirname "$0")"

export __NV_PRIME_RENDER_OFFLOAD=1
export __GLX_VENDOR_LIBRARY_NAME=nvidia

exec ./RangerWalk.x86_64 "$@"

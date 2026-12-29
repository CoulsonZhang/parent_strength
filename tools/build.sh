#!/bin/bash
set -eu
exec "$(dirname "$0")/xcode.sh" build

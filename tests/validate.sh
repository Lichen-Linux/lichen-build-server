#!/usr/bin/env bash

################################
# Validate.sh                  #
#                              #
# This validates each algae    #
#   file for correctness.      #
################################

source $1
PKG_DIR_NAME=$(basename $(dirname "$1"))

if ! [ -v PKG_NAME ]; then
    exit 1
elif [[ $PKG_NAME == *-dev ]]; then
    exit 2
elif [[ $PKG_NAME != $PKG_DIR_NAME ]]; then
    exit 9
fi

if ! [ -v PKG_VER ]; then
    exit 3
fi

if ! [ -v PKG_URL ]; then
    exit 4
elif [[ $PKG_URL != https://* ]]; then
    exit 5
fi

if ! [ -v MAKE_DEPENDS ]; then
    exit 6
fi

if ! declare -F update >/dev/null; then
    exit 7
fi

if ! declare -F build >/dev/null; then
    exit 8
fi

exit 0


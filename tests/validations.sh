#!/usr/bin/env bash

# For err, info, and warn
source ../scripts/helpers.sh

# Validation tests for Algae

pkg_algae_passes_verification() {
    ../scripts/validate.sh "$1"
    VER_PASS=$?
    if [ $VER_PASS -ne 0 ]; then
	err_msg "$1 failed Validation due to: "
	case $VER_PASS in
	    1) err_msg "Missing PKG_NAME" ;;
	    2) err_msg "PKG_NAME contains *-dev. This is reserved for LBS to generate" ;;
	    3) err_msg "PKG_NAME != DIR_NAME. This breaks dependency resolution." ;;
	    4) err_msg "Missing PKG_VER" ;;
	    5) err_msg "Missing PKG_URL" ;;
	    6) err_msg "PKG_URL is invalid" ;;
	    7) err_msg "Missing MAKE_DEPENDS. Keep in mind, even if there are no make dependencies, this still needs to be declared as empty." ;;
	    8) err_msg "Missing build(). Even if the package is ready to be bundled without a build step, this still needs to be declared as an empty~ function." ;;
	esac
    else
	source $1
	info_msg "$1 - Passed Verification"
	info_msg "------------------------"
	info_msg "Metadata: "
	info_msg "PKG_NAME: $PKG_NAME"
	info_msg "PKG_PRETTY?: $PKG_PRETTY"
	info_msg "PKG_DESC?: $PKG_DESC"
	info_msg "PKG_VER: $PKG_VER"
	info_msg "PKG_URL: $PKG_URL"
    fi
}

pkg_algae_passes_verification "$1"

#!/usr/bin/env bash

# Builder.sh
# This must contain two arguments
#   - $1 => Algae
#   - $2 => Pkg Thread Alloc
#   - $3 => Repo Location

set -e

_log_msg() {
    echo "$1" >> "$PKG_LOG_FILE"
}

# Source the file
PKG_DIR_NAME=$(basename "$(dirname "$1")")
# Need this for using files in the algae dir
PKG_SRC_LOC=$(dirname "$1")
LOCK_FILE="${LICHEN_LOCK_DIR}/${PKG_DIR_NAME}.lock"
LATEST_TAG="$(<"$LOCK_FILE")"
source "$1"

# Set up all variables
PKG_THREADS=$2
PKG_LOG_FILE="${LICHEN_LOG_DIR}/$PKG_NAME--$(date '+%B-%d-%Y--%I-%M%p').log"
PKG_FULLNAME="${PKG_NAME}--${LATEST_TAG}"
PKG_WORK_DIR="${LICHEN_WORK_DIR}/${PKG_FULLNAME}"
PKG_DEST_DIR="${PKG_WORK_DIR}/DEST"
PKG_REPO_LOC="$3"

# Before anything else, check if the package.config is present and valid.
_log_msg "$PKG_REPO_LOC"

if [ -f "$PKG_REPO_LOC/package.config" ]; then
    source "$PKG_REPO_LOC/package.config"
    _log_msg "package.config present"
    if declare -F assemble_package >/dev/null; then
        if (( ${#modules[@]} > 0 )); then
	    for module in modules; do
		if ! [ -f "$PKG_REPO_LOC/modules/${modules[module]}.module" ]; then
		    _log_msg "Missing module ${modules[module]}"
		    exit 1
		fi
	    done
	else
	    _log_msg "No modules loaded."
	fi
    else
	_log_msg "No assemble_package function in package.config!"
    fi
else
    _log_msg "No packaging standard present! Please create a package.config in repository root."
fi

mkdir -p "$PKG_WORK_DIR" "$PKG_DEST_DIR"

_log_msg "#########################################"
_log_msg "#########################################"
_log_msg "LBS | Starting build for $PKG_NAME -> $PKG_THREADS threads."
_log_msg "#########################################"
_log_msg "#########################################"
_log_msg ""
_log_msg ""
_log_msg ""
_log_msg ""

if [ -v FLAG_META ]; then
    SRC_ARCHIVE="$PKG_NAME"
    mkdir -p "${LICHEN_CACHE_DIR}/${SRC_ARCHIVE}"
else
    SRC_ARCHIVE="$(basename "$PKG_URL")"
fi

SRC_PATH="${LICHEN_CACHE_DIR}/${SRC_ARCHIVE}"

# Check if the source is already cached

if [ ! -d "$SRC_PATH" ]; then

    # Check whether git / tarball
    if [ -v FLAG_PREPACKAGED ]; then
	_log_msg "Fetching upstream tarball..."
	_log_msg ""
    elif [ -v FLAG_GIT ]; then
	_log_msg "Cloning upstream..."
	_log_msg ""
    elif [ -v FLAG_META ]; then
	_log_msg "Package has no upstream, creating working directory..."
	_log_msg ""
    else
	_log_msg "!!! Package does not have a flag for upstream type! use FLAG_GIT=1 or FLAG_PREPACKAGED=1 !!!"
	_log_msg ""
	exit 1
    fi

	 
    if [ -v FLAG_PREPACKAGED ]; then
	if ! curl -fSL -o "$SRC_PATH" "$PKG_URL"; then
	    _log_msg "!!! PKG_URL failed to curl: [$PKG_URL] !!!"
	    return 1
	fi
    elif [ -v FLAG_GIT ]; then
	git clone "$PKG_URL" "$SRC_PATH"
    fi
else
    _log_msg "Source already cached."
fi

if [ -f "${LICHEN_PKG_DIR}/${PKG_FULLNAME}.lpkg" ]; then
    _log_msg "Package already built and has no updates."
    _log_msg ""
    exit 0
fi

# Extract tarball

if [ -v FLAG_PREPACKAGED ]; then
    if [ -d "$SRC_PATH" ]; then
	_log_msg "Extraction skipped."
	_log_msg ""
	# Skip it if it's a directory
    elif [ -f "$SRC_PATH" ]; then
	_log_msg "Extracting $SRC_PATH"
	_log_msg ""
	mkdir -p "${SRC_PATH}.tmp"
	tar -xf "$SRC_PATH" -C "${SRC_PATH}.tmp" --strip-components 1
	rm -f "$SRC_PATH"
	mv "${SRC_PATH}.tmp" "${SRC_PATH}"
    fi
fi

cd "$SRC_PATH"

# If git, FETCH and checkout VER
if [ -v FLAG_GIT ]; then
    _log_msg "Checking out tag - $LATEST_TAG"
    _log_msg ""
    git fetch origin --tags --force
    git reset --hard
    git clean -fdx
    git checkout -f "${LATEST_TAG}"
fi

_log_msg "Starting build"
_log_msg ""
_log_msg "-----------------------------------------------"
_log_msg ""
build 2>&1 | tee -a "$PKG_LOG_FILE"
BLD_PASS=${PIPESTATUS[0]}
if [ $BLD_PASS -ne 0 ]; then
    _log_msg "-----------------------------------------------"
    _log_msg "Build Fail!"
    exit 1
fi

if [ -v FLAG_META ]; then
    _log_msg "End metapackage"
    exit 0
fi
    
tar -I 'zstd --ultra -22' -cf "${PKG_WORK_DIR}/${PKG_FULLNAME}.lpkg" -C "$PKG_DEST_DIR" .
cp "${PKG_WORK_DIR}/${PKG_FULLNAME}.lpkg" "${LICHEN_PKG_DIR}/${PKG_FULLNAME}.lpkg"

# Create meta
_log_msg "Creating Metadata"
_log_msg ""
echo "PKG_NAME=$PKG_NAME" >> "${LICHEN_META_DIR}/${PKG_FULLNAME}.meta"
echo "PKG_PRETTY=$PKG_PRETTY" >> "${LICHEN_META_DIR}/${PKG_FULLNAME}.meta"
echo "PKG_DESC=$PKG_DESC" >> "${LICHEN_META_DIR}/${PKG_FULLNAME}.meta"
echo "PKG_VER=$LATEST_TAG" >> "${LICHEN_META_DIR}/${PKG_FULLNAME}.meta"
echo "PKG_CHKSUM=$(sha512sum ${PKG_WORK_DIR}/${PKG_FULLNAME}.lpkg | head -c 128)" >> "${LICHEN_META_DIR}/${PKG_FULLNAME}.meta"

_log_msg "Finished build."
_log_msg ""
_log_msg "Cleaning up..."
_log_msg ""

# Added after I ran out of space building the kernel. No real need to keep this stuff around if the package succeeds
rm -rf "$SRC_PATH" "$PKG_WORK_DIR"

exit 0

#!/usr/bin/env bash

######################
# PKGMARK will build #
# a specified pkg    #
# multiple times to  #
# find the most      #
# efficient thread   #
# count.             #
######################

source ../scripts/helpers.sh

if [ $# -eq 0 ]; then
    err_msg "Please run with a *package* path and thread iterations (./pkgbench.sh /home/user/path/to/algae 2,4,8,16,32)"
    exit 1
fi

REPO_ORG="LBS-DEBUG"
REPO_NAME="pkgbench"
REPO_SUPPORTED_ARCH=("x86_64")
LICHEN_TARGET_ARCH="x86_64"

lichen_init
INIT_SUCCESS=$?
if [ $INIT_SUCCESS -ne 0 ]; then
    err_msg "FATAL: Couldn't create necessary directories for Lichen."
    echo ""
    err_msg "Please double check your permissions, and do NOT run Lichen as root."
    exit 1
fi
info_msg "Package: $1"

info_msg "Locking package"

pkg="$1"
pkg_dir=$(basename "$(dirname "$pkg")")
pkg_ver="${pkg%manifest.algae}package.ver"
source "$pkg_ver"
info_msg "Package Name: $pkg_dir"
info_msg "Lock dir: $LICHEN_LOCK_DIR/$pkg_dir.lock"
echo "$LATEST_TAG" > "$LICHEN_LOCK_DIR/$pkg_dir.lock"
export LICHEN_WORK_DIR="${LICHEN_WORK_DIR}"
export LICHEN_LOG_DIR="${LICHEN_LOG_DIR}"
export LICHEN_CACHE_DIR="${LICHEN_CACHE_DIR}"
export LICHEN_META_DIR="${LICHEN_META_DIR}"
export LICHEN_PKG_DIR="${LICHEN_PKG_DIR}"
export LICHEN_LOCK_DIR="${LICHEN_LOCK_DIR}"

IFS=',' read -ra THD_CNTS <<< "$2"

for threads in "${THD_CNTS[@]}"; do
    echo "Will run with $threads threads"
done

for threads in "${THD_CNTS[@]}"; do
    info_msg "Building $pkg_dir with $threads threads..."
    sleep 5
    start_time=$(date +%s)
    ./../scripts/builder.sh "$pkg" "$threads"
    end_time=$(date +%s)
    total_time=$(( end_time - start_time ))
    total_mins=$(( total_time / 60 ))
    total_secs=$(( total_time % 60 ))
    printed_time=$(printf "%02d:%02d" "$total_mins" "$total_secs")
    info_msg "Finished using $threads threads in '$printed_time'." >> "$LICHEN_LOG_DIR/$pkg_dir.log"
    info_msg "Cleaning up..."
    rm -rf "${LICHEN_CACHE_DIR}"
    rm -rf "${LICHEN_PKG_DIR}"
    mkdir -p "${LICHEN_CACHE_DIR}" "${LICHEN_PKG_DIR}"
done
cat "$LICHEN_LOG_DIR/$pkg_dir.log"
info_msg "All runs finished."

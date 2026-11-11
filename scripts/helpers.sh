#!/usr/bin/env bash

print_bar() {
    bar_len=30
    bar_block="#"
    bar_empty=" "
    bar_p_scale=2

    current="$1"
    total="$2"

    percent=$(bc <<< "scale=$bar_p_scale; 100 * $current / $total" )
    block=$(bc <<< "scale=0; $bar_len * $percent / 100" )
    empty=$(bc <<< "scale=0; $bar_len - $block" )

    block_sub_bar=$(printf "%${block}s" | tr " " "${bar_block}")
    empty_sub_bar=$(printf "%${empty}s" | tr " " "${bar_empty}")
    echo -ne "\rProgress: [\033[0;32m${block_sub_bar}\033[0m${empty_sub_bar}] -- [$current/$total]"
}


err_msg() {
    echo -e "\033[31m[XXX]\033[0m $1"
}

info_msg() {
    echo -e "\033[0;32m[>>>]\033[0m $1"
}

warn_msg() {
    echo -e "\033[33m[!!!]\033[0m $1"
}

stamp_time() {
    elapsed_time=$(( end_ts - init_ts ))
    elapsed_mins=$(( elapsed_time / 60 ))
    elapsed_secs=$(( elapsed_time % 60 ))
    final_time=$(printf "%02d:%02d" "$elapsed_mins" "$elapsed_secs")
}

log_pass() {
    end_ts=$(date +%s)
    stamp_time
    echo "[ PASS ]: ['$PKG_NAME'] took ['$final_time']" >> TODO ADD
}

log_fail() {
    end_ts=$(date +%s)
    stamp_time
    echo "[ FAIL ]: ['$PKG_NAME'] took ['$final_time']" >> TODO ADD
}

load_config() {
    if [ -d "$HOME/.config/lichen-build" ]; then
	if [ -f "$HOME/.config/lichen-build/config.lichen" ]; then
	    source "$HOME/.config/lichen-build/config.lichen"
	else
	    err_msg "Config file not found. Copying default..."
	    err_msg "Please edit ~/.config/lichen-build/config.lichen to add a Repository and Architecture."
	    cp config.lichen.default "$HOME/.config/lichen-build/config.lichen"
	    exit 1
	fi
    else
	err_msg "Config directory not found. Creating and copying default..."
	err_msg "Please edit ~/.config/lichen-build/config.lichen to add a Repository and Architecture."
	mkdir -p "$HOME/.config/lichen-build"
	cp config.lichen.default "$HOME/.config/lichen-build/config.lichen"
	exit 1
    fi
}   

lichen_init() {
    REPO_BASENAME=$(basename "${LICHEN_REPO}")
    LICHEN_BASE_DIR="$HOME/LBS"
    LICHEN_BUILD_DIR="${LICHEN_BASE_DIR}/${REPO_BASENAME}-${LICHEN_ARCH}/build"
    LICHEN_LOG_DIR="${LICHEN_BASE_DIR}/${REPO_BASENAME}-${LICHEN_ARCH}/logs"
    LICHEN_PKG_DIR="${LICHEN_BASE_DIR}/${REPO_BASENAME}-${LICHEN_ARCH}/packages"
    LICHEN_META_DIR="${LICHEN_BASE_DIR}/${REPO_BASENAME}-${LICHEN_ARCH}/meta"
    LICHEN_CACHE_DIR="${LICHEN_BASE_DIR}/${REPO_BASENAME}-${LICHEN_ARCH}/src-cache"
    LICHEN_WORK_DIR="${LICHEN_BASE_DIR}/${REPO_BASENAME}-${LICHEN_ARCH}/in-progress"
    LICHEN_UPDATES_DIR="${LICHEN_BASE_DIR}/${REPO_BASENAME}-${LICHEN_ARCH}/updates"
    mkdir -p "$LICHEN_BASE_DIR" "$LICHEN_BUILD_DIR" "$LICHEN_LOG_DIR" "$LICHEN_PKG_DIR" "$LICHEN_META_DIR" "$LICHEN_CACHE_DIR" "$LICHEN_WORK_DIR" "$LICHEN_UPDATES_DIR"
}

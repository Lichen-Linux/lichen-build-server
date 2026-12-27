#!/usr/bin/env bash

print_bar() {
    bar_len=30
    bar_block="#"
    bar_empty=" "
    bar_p_scale=2

    current="$1"
    total="$2"
    PRETEXT="$3"
    POSTTEXT="$4"
    END_CHAR="${5:-\r}"
    
    percent=$(bc <<< "scale=$bar_p_scale; 100 * $current / $total" )
    block=$(bc <<< "scale=0; $bar_len * $percent / 100" )
    empty=$(bc <<< "scale=0; $bar_len - $block" )

    block_sub_bar=$(printf "%${block}s" | tr " " "${bar_block}")
    empty_sub_bar=$(printf "%${empty}s" | tr " " "${bar_empty}")
    echo -ne "\r${PRETEXT}: [\033[0;32m${block_sub_bar}\033[0m${empty_sub_bar}] -- [$current/$total] ${POSTTEXT}${END_CHAR}"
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

sched_info_msg() {
    if ! [ -v LICHEN_SUPRESS_SCHEDULER_MESSAGES ]; then
	echo -e "\033[0;32m[SCHEDULER]:\033[0m $1"
    fi
}

sched_err_msg() {
    echo -e "\033[31m[SCHEDULER]:\033[0m $1"
}

sched_warn_msg() {
    echo -e "\033[33m[SCHEDULER]:\033[0m $1"
}

check_git_tag() {
    # $1 = Git Directory
    # $2 = If set to any value, treats the update as needing a relaunch
    # $3 = If set to any value, forces update
    git -C "$1" remote update
    update_selected=0
    if ! git -C "$1" status -uno | grep -i "up to date"; then
	if ! [[ -n "$3" ]]; then
	    git -C "$1" pull
	    echo "Please re-launch LBS."
	    exit 0
	fi
	read -p "There is an update available, update now? (Y/n): " choice

	case $choice in
	    [Yy]* ) update_selected=1 ;;
	    [Nn]* ) update_selected=0 ;;
	    *) update_selected=1 ;;
	esac

	if [ $update_selected -eq 1 ]; then
	    git -C "$1" pull
	    if [[ -n "$2" ]]; then
		echo "Please re-launch LBS."
		exit 0
	    fi
	    echo "Update finished."
        else
	    echo "Skipping update."
	fi
    fi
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
	    err_msg "Please edit ~/.config/lichen-build/config.lichen to add a Repository."
	    cp config.lichen.default "$HOME/.config/lichen-build/config.lichen"
	    exit 1
	fi
    else
	err_msg "Config directory not found. Creating and copying default..."
	err_msg "Please edit ~/.config/lichen-build/config.lichen to add a Repository."
	mkdir -p "$HOME/.config/lichen-build"
	cp config.lichen.default "$HOME/.config/lichen-build/config.lichen"
	exit 1
    fi
}   

lichen_init() {
    if [ -v LICHEN_TARGET_ARCH ]; then
	LICHEN_BASE_DIR="${LBS_PACKAGE_STORE}/LBS/${REPO_ORG}/${REPO_NAME}-${LICHEN_TARGET_ARCH}"
    else
	LICHEN_BASE_DIR="${LBS_PACKAGE_STORE}/LBS/${REPO_ORG}/${REPO_NAME}"
    fi
    LICHEN_BUILD_DIR="${LICHEN_BASE_DIR}/build"
    LICHEN_LOG_DIR="${LICHEN_BUILD_DIR}/logs"
    LICHEN_PKG_DIR="${LICHEN_BASE_DIR}/packages"
    LICHEN_META_DIR="${LICHEN_BASE_DIR}/meta"
    LICHEN_CACHE_DIR="${LICHEN_BUILD_DIR}/src-cache"
    LICHEN_WORK_DIR="${LICHEN_BUILD_DIR}/in-progress"
    LICHEN_UPDATES_DIR="${LICHEN_BUILD_DIR}/updates"
    LICHEN_LOCK_DIR="${LBS_PACKAGE_STORE}/LBS/${REPO_ORG}/${REPO_NAME}/lock"
    LICHEN_BUILD_STATE_DIR="${LICHEN_BUILD_DIR}/sched_state"
    mkdir -p "$LICHEN_BASE_DIR" "$LICHEN_BUILD_DIR" "$LICHEN_LOG_DIR" "$LICHEN_PKG_DIR" "$LICHEN_META_DIR" "$LICHEN_CACHE_DIR" "$LICHEN_WORK_DIR" "$LICHEN_UPDATES_DIR" "$LICHEN_LOCK_DIR"
    INIT_SUCCESS=$?
    if [ -d "$LICHEN_BUILD_STATE_DIR" ]; then
	rm -rf "$LICHEN_BUILD_STATE_DIR"
    fi
}

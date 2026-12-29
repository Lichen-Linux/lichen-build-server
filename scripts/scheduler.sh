#!/usr/bin/env bash

source scripts/helpers.sh

export LICHEN_WORK_DIR="${LICHEN_WORK_DIR}"
export LICHEN_LOG_DIR="${LICHEN_LOG_DIR}"
export LICHEN_CACHE_DIR="${LICHEN_CACHE_DIR}"
export LICHEN_META_DIR="${LICHEN_META_DIR}"
export LICHEN_PKG_DIR="${LICHEN_PKG_DIR}"
export LICHEN_LOCK_DIR="${LICHEN_LOCK_DIR}"

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    echo "This script must be sourced in order to function correctly."
    exit 1
fi

_scheduler_get_load() {
    local load=0
    local score_file

    if [[ -d "$LICHEN_BUILD_STATE_DIR" ]]; then
	for score_file in "$LICHEN_BUILD_STATE_DIR"/*; do
	    [[ -e "$score_file" ]] || continue
	    local filename
	    filename=$(basename "$score_file")
	    local score="${filename##*_}"
	    [[ "$score" =~ ^[0-9]+$ ]] || score=1
	    load=$((load + score))
	done
    fi
    echo "$load"
}

draw_tui() {
    local current_load=0
    local now header bar_util bar_prog pid pkg score row
    local clr=$'\033[K'
    local nl=$'\n'

    # Get all of this ready beforehand and draw the whole thing at once
    # Very tired of the flicker and this code was VERY sloppy to begin with
    
    current_load=$(_scheduler_get_load)
    printf -v now '%(%a %b %d %H:%M:%S %Z %Y)T' -1
    header=$(info_msg "LBS | Building [$REPO_ORG] - [$REPO_NAME]")
    bar_util=$(print_bar -v "$bar_util" "$current_load" "$LICHEN_MAX_JOBS" "Utilization" "Threads" "" "")
    bar_prog=$(print_bar -v "$bar_prog" "$pkg_total_count" "$LICHEN_REPO_ALGAE_CNT" "Progress   " "Pkgs" "" "")

    local frame=$'\033[?2026h\033[H'
    frame+="${clr}${nl}${clr}${nl}"
    frame+="${header}${clr}${nl}"
    frame+="${clr}${nl}${clr}${nl}"
    frame+="###################################################${clr}${nl}"
    frame+="Active Builds (${#pkg_pids[@]} running)${clr}${nl}"
    frame+="###################################################${clr}${nl}"
    if (( ${#pkg_pids[@]} == 0 )); then
	frame+="    Waiting for available threads...${clr}${nl}"
    else
	for pid in "${!pkg_pids[@]}"; do
	    pkg="${pkg_pids[$pid]}"
	    score="${pkg_scores[$pid]:-?}"
	    printf -v row '%-22s | PID: %-6s | Threads: %s' "$pkg" "$pid" "$score"
	    frame+="${row}${clr}${nl}"
	done
    fi
    frame+="###################################################${clr}${nl}"
    frame+="${clr}${nl}${clr}${nl}"
    frame+="${bar_util}${clr}${nl}"
    frame+="${bar_prog}${clr}${nl}"
    frame+="${clr}${nl}${clr}${nl}"
    frame+="${now}${clr}${nl}"
    frame+=$'\033[J\033[?2026l'

    # draw
    printf '%s' "$frame"
}


run_scheduler() {
    sched_info_msg "Initializing..."
    
    declare -n build_order_ref="$1"
    declare -n depends_map_ref="$2"
    declare -n priority_map_ref="$3"
    declare -n builder_map_ref="$4"

    declare -A pkg_pids=()
    pkg_total_count=0
    
    mkdir -p "$LICHEN_BUILD_STATE_DIR"
    trap 'rm -rf "$LICHEN_BUILD_STATE_DIR"' RETURN
    
    sched_info_msg "Available Threads: $LICHEN_MAX_JOBS"
    echo ""
    # PENDING, READY, IN_PROGRESS, PASSED, FAILED
    declare -A pkg_state=()
    for pkg in "${build_order_ref[@]}"; do
	pkg_state["$pkg"]="PENDING"
    done

    sched_info_msg "Initialized!"
    init_ts=$(date +%s)
    while true; do
	
	# kill finished bg jobs
	if [[ -d "$LICHEN_BUILD_STATE_DIR" ]] && compgen -G "$LICHEN_BUILD_STATE_DIR/*" > /dev/null; then
	    local pid_file pid
	    for pid_file in "$LICHEN_BUILD_STATE_DIR"/*; do
		[[ -e "$pid_file" ]] || continue
		local pid_fn=$(basename "$pid_file")

		pid="${pid_fn%%_*}"
		
		if ! kill -0 "$pid" 2>/dev/null; then
		    finished_pkg="${pkg_pids[$pid]:-unknown}"
		    
		    if ! wait "$pid"; then
			sched_err_msg "Build process for '${pkg_pids[$pid]}' failed!"
			pkg_state["$finished_pkg"]="FAILED"
			return 1
		    else
			# sched_info_msg "Package '$finished_pkg:PID($pid) PASSED!'"
			pkg_state["$finished_pkg"]="PASSED"
			pkg_total_count=$((pkg_total_count + 1))
		    fi
		    unset pkg_pids["$pid"]
		    rm -rf "$pid_file"
		fi
	    done
	fi

	local all_done=true
	local pkg status priority score current_load

	for pkg in "${build_order_ref[@]}"; do
	    status="${pkg_state[$pkg]}"
	    [[ "$status" == "PASSED" || "$status" == "FAILED" ]] && continue
	    all_done=false

	    # Check if package's deps are built already
	    if [[ "$status" == "PENDING" ]]; then
		local deps="${depends_map_ref[$pkg]:-}"
		local deps_met=true
		for dep in $deps; do
		    # if dep is in our build tree and not built yet, wait
		    if [[ -n "${builder_map_ref[$dep]:-}" && "${pkg_state[$dep]:-}" != "PASSED" ]]; then
			deps_met=false
			break
		    fi
		done

		if [[ "$deps_met" == "true" ]]; then
		    pkg_state[$pkg]="READY"
		    status="READY"
		fi
	    fi

	    # Launch 'READY' status pkgs if job budget allows
	    if [[ "$status" == "READY" ]]; then
		priority="${priority_map_ref[$pkg]:-5}"
		path="${builder_map_ref[$pkg]}"
		# Required slots = % of MAX_JOBS
		[[ $priority -lt 1 ]] && priority=1 # Make sure that the package takes at least 1 thread
		[[ $priority -gt $LICHEN_MAX_JOBS ]] && score=$LICHEN_MAX_JOBS # Clamp to max jobs (this shouldn't happen permitted no package lists over 100%, but let's just cover it)

		min=$(( (priority + 1) / 2 ))
		
		current_load=$(_scheduler_get_load)
		free_threads=$(( LICHEN_MAX_JOBS - current_load ))
		if [[ $((current_load + priority)) -le "$LICHEN_MAX_JOBS" ]]; then
		    if (( free_threads >= priority )); then
			score=$priority
		    elif (( free_threads >= min )); then
			score=$free_threads
		    else
			continue
		    fi
		    pkg_state[$pkg]="IN_PROGRESS"

		    (
			./scripts/builder.sh $path $score $LICHEN_REPO > /dev/null 2>&1
		    ) &
		    child_pid=$!
		    pkg_pids["$child_pid"]="$pkg"
		    mkdir -p "$LICHEN_BUILD_STATE_DIR"
		    touch "$LICHEN_BUILD_STATE_DIR/${child_pid}_${score}"
		    # sched_info_msg "Began [$pkg:PID($child_pid)] || [$score/$LICHEN_MAX_JOBS]"
		fi
	    fi
	done
	"$all_done" && break
	draw_tui
	sleep 0.4
    done

    echo -ne "\n\n\n"
    end_ts=$(date +%s)
    stamp_time
    sched_info_msg "[$REPO_ORG]-[$REPO_NAME]: Built in '$final_time'."
    return 0
}


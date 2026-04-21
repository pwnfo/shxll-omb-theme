#! bash

SHXLL_CHAR="λ"

SHXLL_RESET='\[\033[0m\]'
SHXLL_PURPLE='\[\033[35m\]'
SHXLL_GREEN='\[\033[32m\]'
SHXLL_RED='\[\033[31m\]'
SHXLL_BLUE='\[\033[34m\]'
SHXLL_YELLOW='\[\033[33m\]'
SHXLL_GRAY='\[\033[90m\]'
SHXLL_OLIVE='\[\033[38;5;3m\]'

__shxll_theme_cmd_started=0
__shxll_theme_cmd_start=0
__shxll_theme_cmd_armed=1
__shxll_theme_prev_debug_trap=""

__shxll_theme_last_clock=""
__shxll_theme_force_clock=1

__shxll_theme_in_prompt=0
__shxll_theme_last_pwd=""
__shxll_theme_last_git_segment=""
__shxll_theme_last_venv=""
__shxll_theme_cached_venv=""

__shxll_theme_prev_debug_trap_src="$(trap -p DEBUG)"
if [[ $__shxll_theme_prev_debug_trap_src =~ ^trap\ --\ \'(.*)\'\ DEBUG$ ]]; then
	__shxll_theme_prev_debug_trap="${BASH_REMATCH[1]}"
fi
unset __shxll_theme_prev_debug_trap_src

__shxll_theme_now() {
	if [[ -n ${EPOCHREALTIME-} ]]; then
		local sec frac
		sec=${EPOCHREALTIME%%[.,]*}
		frac=${EPOCHREALTIME#*[.,]}
		frac=${frac:0:3}
		printf '%s%03d' "$sec" "$((10#${frac:-0}))"
	else
		printf '%(%s%3N)T' -1
	fi
}

__shxll_theme_print_clock() {
	local clock_now
	printf -v clock_now '%(%H:%M)T' -1

	if [[ $__shxll_theme_force_clock -eq 1 || $clock_now != $__shxll_theme_last_clock ]]; then
		printf '\033[90m⌞ %s ⌟\033[0m\n' "$clock_now"
		__shxll_theme_last_clock="$clock_now"
	fi

	__shxll_theme_force_clock=0
}

__shxll_theme_debug_trap() {
	[[ $__shxll_theme_in_prompt -eq 1 ]] && return

	if [[ $BASH_COMMAND == clear || $BASH_COMMAND == reset || $BASH_COMMAND == cls ]]; then
		__shxll_theme_force_clock=1
	fi

	if [[ $__shxll_theme_cmd_armed -eq 1 && $__shxll_theme_cmd_started -eq 0 ]]; then
		__shxll_theme_cmd_start=$(__shxll_theme_now)
		__shxll_theme_cmd_started=1
		__shxll_theme_cmd_armed=0
	fi

	if [[ -n $__shxll_theme_prev_debug_trap ]]; then
		eval -- "$__shxll_theme_prev_debug_trap"
	fi
}

trap '__shxll_theme_debug_trap' DEBUG

__shxll_theme_git_segment() {
	if [[ $PWD == "$__shxll_theme_last_pwd" ]]; then
		printf '%s' "$__shxll_theme_last_git_segment"
		return
	fi

	local branch dirty_state color segment=""

	if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
		branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null)
		if [[ -z $branch ]]; then
			branch=$(git rev-parse --short HEAD 2>/dev/null)
		fi

		dirty_state=$(git status --porcelain 2>/dev/null)

		if [[ -n "$dirty_state" ]]; then
			color="$SHXLL_YELLOW"
		else
			color="$SHXLL_BLUE"
		fi

		segment=" ϟ ${color}${branch}${SHXLL_RESET}"
	fi

	__shxll_theme_last_pwd=$PWD
	__shxll_theme_last_git_segment=$segment
	printf '%s' "$segment"
}

__shxll_theme_get_venv() {
	local venv=${VIRTUAL_ENV-}
	if [[ $venv == "$__shxll_theme_last_venv" ]]; then
		printf '%s' "$__shxll_theme_cached_venv"
		return
	fi

	local out=""
	if [[ -n $venv ]]; then
		out="${SHXLL_OLIVE}(${venv##*/})${SHXLL_RESET} "
	fi

	__shxll_theme_last_venv=$venv
	__shxll_theme_cached_venv=$out
	printf '%s' "$out"
}

__shxll_theme_prompt_command() {
	local exit_code=$?
	local scm_segment=""
	local python_venv=""
	local ps_username=""
	local ps_path=""
	local ps_user_mark=""
	local status=""
	local time_str=""

	__shxll_theme_in_prompt=1

	__shxll_theme_print_clock

	if [[ $__shxll_theme_cmd_started -eq 1 ]]; then
		local now elapsed_ms
		now=$(__shxll_theme_now)
		elapsed_ms=$((now - __shxll_theme_cmd_start))

		if ((elapsed_ms > 500)); then
			time_str="${SHXLL_GRAY}${elapsed_ms}ms${SHXLL_RESET} "
		fi
	fi

	__shxll_theme_cmd_started=0

	python_venv=$(__shxll_theme_get_venv)
	scm_segment=$(__shxll_theme_git_segment)

	ps_username="${SHXLL_PURPLE}\u${SHXLL_RESET}"
	ps_path="${SHXLL_GREEN}\w${SHXLL_RESET}"
	ps_user_mark="${SHXLL_RED}${SHXLL_CHAR}${SHXLL_RESET}"

	if [[ $exit_code -ne 0 ]]; then
		status="${SHXLL_RED}(${exit_code})${SHXLL_RESET} "
	fi

	PS1="$python_venv$ps_username:$ps_path$scm_segment $time_str$status$ps_user_mark "

	__shxll_theme_cmd_armed=1
	__shxll_theme_in_prompt=0
}

__shxll_prev_prompt_command=${PROMPT_COMMAND-}
PROMPT_COMMAND="__shxll_theme_prompt_command"
if [[ -n $__shxll_prev_prompt_command ]]; then
	PROMPT_COMMAND="__shxll_theme_prompt_command; $__shxll_prev_prompt_command"
fi

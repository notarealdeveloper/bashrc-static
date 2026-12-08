# bashrc-static
# One interactive Bash startup file, in exec then personal order.
# Requires Bash 4.4 or later. Try it with bash --rcfile ./bashrc -i.
# make install copies this file. make develop links to it.
# Both save the previous ~/.bashrc as ~/.bashrc.old when replacing it.
# Optional commands use tools installed on the host when invoked.

[[ $- == *i* ]] || return 0
if ((BASH_VERSINFO[0] < 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] < 4))); then
    printf '%s\n' 'bashrc-static requires Bash 4.4 or later.' >&2
    return 0
fi

# exec/etc/bashrc

export EXEC="${EXEC:-$HOME/src/exec}"
export DESKTOP="$HOME/Desktop"
if [[ -z ${EDITOR:-} ]]; then
    if command -v vim >/dev/null 2>&1; then
        EDITOR=vim
    else
        EDITOR=vi
    fi
fi
export EDITOR VISUAL="${VISUAL:-$EDITOR}" GEDITOR="${GEDITOR:-gedit}"
if [[ -z ${TERMINAL:-} ]]; then
    for bashrc_terminal in ghostty gnome-terminal; do
        if command -v "$bashrc_terminal" >/dev/null 2>&1; then
            export TERMINAL="$bashrc_terminal"
            break
        fi
    done
    unset bashrc_terminal
fi

shopt -s globstar extglob histappend
shopt -s checkjobs 2>/dev/null || :
HISTFILESIZE=100000
HISTSIZE=10000

_bashrc_complete() {
    if [[ $(type -t complete) == builtin ]]; then
        builtin complete "$@"
    fi
}

# exec/lib/bash/os.sh

case ${OSTYPE:-} in
    darwin*) UNAME=Darwin ;;
    linux*) UNAME=Linux ;;
    msys*|mingw*) UNAME=MINGW ;;
    *) UNAME=$(command uname 2>/dev/null) || UNAME= ;;
esac

is_mac() { [[ $UNAME == Darwin ]]; }
is_linux() { [[ $UNAME == Linux ]]; }
is_windows() { [[ $UNAME == MINGW* ]]; }
is_bash() { [[ -n ${BASH_VERSION:-} ]]; }
is_zsh() { [[ -n ${ZSH_VERSION:-} ]]; }
is_bash_ancient() { ((BASH_VERSINFO[0] < 4)); }

have() {
    if [[ -z ${1-} ]]; then
        printf 'usage: %s <cmd>\n' "${FUNCNAME[0]}" >&2
        return 1
    fi
    type -- "$1" &>/dev/null
}

# exec/lib/bash/colors.sh

# Colors (for colored output in scripts and functions, e.g., log, die, etc.)
end="\e[00m"
bla="${end}\e[1;30m"
red="${end}\e[1;31m"
gre="${end}\e[1;32m"
yel="${end}\e[1;33m"
blu="${end}\e[1;34m"
pur="${end}\e[1;35m"
cya="${end}\e[1;36m"
gra="${end}\e[1;37m"
whi="${end}\e[1;39m"

# Prompt colors (for colorizing the PS1 variable, etc.)
_bla="\[$bla\]"
_red="\[$red\]"
_gre="\[$gre\]"
_yel="\[$yel\]"
_blu="\[$blu\]"
_pur="\[$pur\]"
_cya="\[$cya\]"
_gra="\[$gra\]"
_whi="\[$whi\]"
_end="\[$end\]"

# exec/lib/bash/log.sh

log() {
    local ending=$'\n'
    if [[ ${1-} == --no-newline ]]; then
        ending=
        shift
    fi
    printf '%b%s%b%s' "${blu}[${whi}*${blu}]${whi} " "$*" "$end" "$ending"
}

log2() {
    local ending=$'\n'
    if [[ ${1-} == --no-newline ]]; then
        ending=
        shift
    fi
    printf '%b%s%b%s' "  ${yel}->${whi} " "$*" "$end" "$ending"
}

glog() {
    local ending=$'\n'
    if [[ ${1-} == --no-newline ]]; then
        ending=
        shift
    fi
    if command -v zenity >/dev/null 2>&1; then
        zenity --info --width 300 --text="$*"
    elif command -v xcowsay >/dev/null 2>&1; then
        xcowsay "$*"
    else
        printf '%s%s' "$*" "$ending"
    fi
}

die() {
    if (($#)); then
        printf '%b%s%b\n' "${red}ERROR${whi}: " "$*" "$end" >&2
    fi
    if [[ $- == *i* ]]; then
        kill -s INT "$BASHPID"
        return 1
    fi
    exit 1
}

# exec/lib/bash/paths.sh

add_to_path () {
    # taken from /etc/profile on archlinux
    case ":${PATH:-}:" in
        # if $1 is in the PATH, do nothing
        *:"$1":*) ;;
        # otherwise, add it to the end of PATH, keeping things
        # syntactically correct in the case where PATH is unset
        *) PATH="${PATH:+$PATH:}$1";;
    esac
}

_remove_from_path () {
    [[ $# -eq 2 ]] || return 1
    local var=$1 dir=$2
    [[ -n $dir ]] || return 0
    [[ ${!var+x} ]] || return 0
    local path=":${!var}:"

    # Keep separators around each match so only complete entries are removed.
    while [[ $path == *:"$dir":* ]]; do
        path=${path/":$dir:"/:}
    done
    path=${path#:}
    printf -v "$var" '%s' "${path%:}"
}

remove_from_path () {
    _remove_from_path PATH "$@"
}

add_to_man_path () {
    case ":${MANPATH:-}:" in
        *:"$1":*) ;;
        *)
            # The trailing colon includes man's default search path.
            if [[ -z ${MANPATH:-} ]]; then
                MANPATH="$1:"
            elif [[ $MANPATH == *: ]]; then
                MANPATH="${MANPATH}$1:"
            else
                MANPATH="${MANPATH}:$1:"
            fi
            ;;
    esac
}

remove_from_man_path () {
    _remove_from_path MANPATH "$@"
}

add_to_python_path () {
    case ":${PYTHONPATH:-}:" in
        *:"$1":*) ;;
        *) PYTHONPATH="${PYTHONPATH:+$PYTHONPATH:}$1";;
    esac
}

remove_from_python_path () {
    _remove_from_path PYTHONPATH "$@"
}

add_to_ld_library_path () {
    case ":${LD_LIBRARY_PATH:-}:" in
        *:"$1":*) ;;
        *) LD_LIBRARY_PATH="${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}$1";;
    esac
}

remove_from_ld_library_path () {
    _remove_from_path LD_LIBRARY_PATH "$@"
}

for bashrc_dir in "$EXEC/lib/bash" "$EXEC/bin" "$EXEC/bin3"; do
    if [[ -d $bashrc_dir ]]; then
        remove_from_path "$bashrc_dir"
        PATH="$bashrc_dir${PATH:+:$PATH}"
    fi
done
for bashrc_dir in "$HOME/world/bin" "$HOME/.global/bin"; do
    if [[ -d $bashrc_dir ]]; then add_to_path "$bashrc_dir"; fi
done
if [[ -d $EXEC/share/man ]]; then add_to_man_path "$EXEC/share/man"; fi
if [[ -d $EXEC/lib/python ]]; then add_to_python_path "$EXEC/lib/python"; fi
unset bashrc_dir
export PATH MANPATH PYTHONPATH LD_LIBRARY_PATH

# exec/lib/bash/which.sh

resolve() {
    local name=${1:?usage: resolve <command>}
    printf '%s\n' "${BASH_ALIASES[$name]:-$name}"
}

_bashrc_command_file() {
    local name
    name=$(resolve "$1") || return
    type -P -- "${name%% *}"
}

ew() {
    local path
    path=$(_bashrc_command_file "$1") || return
    "$EDITOR" "$path"
}
jw() { ew "$@"; }
pw() { ew "$@"; }
rw() { ew "$@"; }
ww() { ew "$@"; }
xw() { ew "$@"; }

cw() {
    local path
    path=$(_bashrc_command_file "$1") || return
    cat -- "$path"
}
crw() { cw "$@"; }
erw() { ew "$@"; }

lddw() {
    local path
    path=$(_bashrc_command_file "$1") || return
    ldd "$path"
}
pew() {
    local path
    path=$(which.py "$1") || return
    "$EDITOR" "$path"
}
pcw() {
    local path
    path=$(which.py "$1") || return
    cat -- "$path"
}
pcddn() {
    local path
    path=$(which.py "$1") || return
    [[ -d $path ]] || path=${path%/*}
    pushd -- "$path" >/dev/null
}

# exec/lib/bash/ps1.sh

shorter_prompt() { export PS1="${PS1//\\w/\\W}"; }
longer_prompt() { export PS1="${PS1//\\W/\\w}"; }

clip_prompt_if_its_super_long() {
    if ((${#PWD} > 30)); then shorter_prompt; fi
}

alias sp='shorter_prompt'
alias lp='longer_prompt'

# exec/lib/bash/dirs.sh

userprompt() {
    export PS1="${PS1/\\u/user}"
}

USERprompt() {
    export PS1="${PS1/user/\\u}"
}

dir_in_dirs() {
    local key="${1:-}"
    [[ -n $key ]] || return 1
    local val="${dirs[$key]:-}"
    [[ -n "$val" ]]
}

dir_exists() {
    # returns true if dirs[$1] exists in the filesystem
    local key="${1:-}"
    [[ -n $key ]] || return 1
    local val="${dirs[$key]:-}"
    [[ -d "$val" ]]
}

dir_exists_raw() {
    local key="$1"
    [[ -d "$key" ]]
}

dir_is_available() {
    local key="${1:-}"
    [[ -n $key ]] || return 1
    local val="${dirs[$key]:-}"
    # need double bracket [[ ]] for the first one.
    [[ -n "$val" ]] && [[ -d "$val" ]]
}

builtin unalias c 2>/dev/null || :
c() {
    case ${1-} in
        '') cd; return ;;
        -|..) cd "$1"; return ;;
    esac

    local path
    # Resolve the shortcut through the dirs array.
    path=$(CDPATH= p "$1") || return
    path=$(CDPATH= builtin cd -P -- "$path" && builtin pwd -P) || return
    pushd -- "$path" >/dev/null || return
    clip_prompt_if_its_super_long
}

p() {
    local key="${1:-}" suffix= path=
    # Resolve CDPATH destinations without changing the caller's directory.
    if [[ -n ${CDPATH-} && -n $key && $key != - && ! -d $key ]] &&
        path=$(builtin cd -- "$key" >/dev/null 2>&1 && builtin pwd); then
        printf '%s\n' "$path"
        return
    fi

    # The longest matching key wins: an explicit exec/etc key can point
    # somewhere other than the etc directory beneath exec.
    while [[ -n $key ]]; do
        path="${dirs[$key]:-}"
        [[ -n $path ]] && break
        [[ $key == */* ]] || break
        suffix="/${key##*/}$suffix"
        key="${key%/*}"
    done

    if [[ -n $path ]]; then
        [[ -n $suffix ]] && path="${path%/}$suffix"
    elif [[ -d ${1:-} ]]; then
        path="$1"
    else
        echo "The key ${1:-} is not in the list of available dirs." >&2
        return 2
    fi

    if [[ ! -d $path ]]; then
        echo "The path doesn't exist: $path" >&2
        return 1
    fi
    printf '%s\n' "$path"
}

o() {
    local path
    if [[ -f ${1:-} ]]; then
        path="$1"
    else
        path=$(p "${1:-}") || return
    fi
    if is_mac; then command open "$path"; else command xdg-open "$path"; fi
}

with() {
    # creates a symlink in the current directory to a directory in dirs
    local path
    path=$(p "${1:-}") || return
    ln -s -- "$path" .
}

ensure_in() {
    local path
    path=$(p "${1:-}") || return
    path=$(CDPATH= builtin cd -P -- "$path" && builtin pwd -P) || return
    [[ $PWD -ef $path ]] && return 0
    pushd -- "$path" >/dev/null || return
    clip_prompt_if_its_super_long
}

push() {
    local path dir
    path=$(p "${1:-}") || return
    pushd -- "$path" >/dev/null || return
    dir=${PWD##*/}
    printf '%b%s%b\n' "${whi}...${red}(${blu}" "$dir" "${whi}$end" >&2
}
pop() {
    local dir=${PWD##*/}
    popd >/dev/null || return
    printf '%b%s%b\n\n' "${whi}...${blu}" "$dir" "${red})$end" >&2
}


# bash completions

_bash_complete_using_dirs_array() {
    local word="${2-${COMP_WORDS[COMP_CWORD]}}" key parent path
    COMPREPLY=()
    if [[ ${1-} == c ]]; then
        local CDPATH=
    fi

    # $2 has its opening quote removed. Decode unquoted backslash escapes
    # without eval; ordinary filesystem paths use Bash's native completion.
    if [[ ${COMP_WORDS[COMP_CWORD]} != [\'\"]* ]]; then
        IFS= read word <<< "$word"
    fi

    for key in "${!dirs[@]}"; do
        [[ $key == "$word"* ]] || continue
        if [[ $word == */* ]]; then
            COMPREPLY+=("${dirs[$key]}")
        else
            COMPREPLY+=("$key/")
        fi
    done

    [[ $word == */* ]] || return 0
    parent=$(p "${word%/*}" 2>/dev/null) || return 0
    [[ $parent != "${word%/*}" ]] || return 0
    parent="${parent%/}"
    # A shortcut shadows any directory with the same name in PWD.
    compopt +o dirnames 2>/dev/null || :

    # Real paths let Readline recognize directories and quote their names.
    # Once expanded, subsequent Tabs fall through to native directory completion.
    for path in "$parent"/"${word##*/}"*/; do
        [[ -d $path ]] || continue
        path="${path%/}"
        key="${word%/*}/${path##*/}"
        [[ -n ${dirs[$key]:-} ]] && continue
        COMPREPLY+=("$path")
    done
}

if [[ -n ${BASH_VERSION:-} ]]; then
    _bashrc_complete -o dirnames -o filenames -o nospace -F _bash_complete_using_dirs_array \
        c o p with push ensure_in
fi

unset dirs files
declare -gA dirs=(
    [a]="$HOME/src/a"
    [exec]="$EXEC"
    [exec/bin]="$EXEC/bin"
    [exec/lib]="$EXEC/lib"
    [exec/etc]="$EXEC/etc"
    [lord]="$EXEC/etc/lord"
)
declare -gA files=(
    [bashrc]="$HOME/.bashrc"
    [bashrc/exec]="$EXEC/etc/bashrc"
)

# exec/lib/bash/python.sh

venv() {
    local PYTHON=${PYTHON:-python} name env
    if [[ -z ${1-} ]]; then
        echo "usage: $FUNCNAME <name>"
        return
    fi
    name="$1"
    export VIRTUAL_ENV_DISABLE_PROMPT=1
    if [[ $(type -t deactivate) == function ]]; then
        deactivate
    fi
    if [[ $name == main ]]; then
        export PS1="${_gre}\u${_red}@${_blu}\h${_pur} \w ${_blu}\$${_end} "
    fi
    env="$HOME/env/$name"
    if [[ ! -e "$env" ]]; then
        mkdir -p "$(dirname "$env")"
        "$PYTHON" -m venv --system-site-packages "$env" || return
        source "$env/bin/activate" || return
        "$env/bin/python" -m pip install --upgrade pip ipython > /dev/null
    else
        source "$env/bin/activate"
    fi
}

penv() { venv "$@"; }

venv13() {
    PYTHON=python3.13 venv "$@"
}

venv14() {
    PYTHON=python3.14 venv "$@"
}

venv15() {
    PYTHON=python3.15 venv "$@"
}

venv13t() {
    PYTHON=python3.13t venv "$@"
}

venv14t() {
    PYTHON=python3.14t venv "$@"
}

venv15t() {
    PYTHON=python3.15t venv "$@"
}

penv13() {
    PYTHON=python3.13 penv "$@"
}

penv14() {
    PYTHON=python3.14 penv "$@"
}

penv15() {
    PYTHON=python3.15 penv "$@"
}

penv13t() {
    PYTHON=python3.13t penv "$@"
}

penv14t() {
    PYTHON=python3.14t penv "$@"
}

penv15t() {
    PYTHON=python3.15t penv "$@"
}

rmenv() {
    local path
    path=$(type -P python) || path=
    if [[ -n ${VIRTUAL_ENV:-} && -d $VIRTUAL_ENV &&
          $VIRTUAL_ENV == "$HOME/"* && $path == "$VIRTUAL_ENV/bin/"* ]]; then
        printf '%s: removing env %s and deactivating\n' "${FUNCNAME[0]}" "$VIRTUAL_ENV"
        rm -r -- "$VIRTUAL_ENV" && deactivate
    else
        echo "${FUNCNAME}: doing nothing."
    fi
}

wenv() {
    printf '%s\n' "${VIRTUAL_ENV:-}"
}

senv() {
    if [[ -d "$PWD/.venv" ]]; then
        source .venv/bin/activate
    fi
    clip_prompt_if_its_super_long
}

fenv() {
    deactivate
}

activate() {
    if [[ -z ${1-} ]]; then
        echo "usage: activate <env>"
        return 1
    fi
    if [[ ! -d "$HOME/env" ]]; then
        echo "directory does not exist: $HOME/env"
        return 1
    fi
    source "$HOME/env/${1}/bin/activate"
}

python_warnings_off() {
    export PYTHONWARNINGS=ignore
}

python_warnings_on() {
    unset PYTHONWARNINGS
}

python_venv_prompt_off() {
    export VIRTUAL_ENV_DISABLE_PROMPT=1
}

python_venv_prompt_on() {
    export VIRTUAL_ENV_DISABLE_PROMPT=
}

import() {
    # save yourself from pasting python code into the shell lol
    die "This is the shell."
}

# python locations
cdusp() {
    local path
    path=$(python -c "import site; print(site.getusersitepackages())") || return
    pushd -- "$path"
}

# bash completions


_bash_complete_using_venvs() {
    local current="${COMP_WORDS[COMP_CWORD]}" path
    COMPREPLY=()
    for path in "$HOME/env/$current"*; do
        [[ -d $path ]] && COMPREPLY+=("${path##*/}")
    done
    return 0
}

_bashrc_complete -F _bash_complete_using_venvs activate venv penv

# Exec prompt and history

if [[ ${TERM:-dumb} == dumb ]]; then
    PS1='\u@\h \w \$ '
    PS2='>> '
elif ((EUID == 0)); then
    PS1="${_red}\u${_gre}@${_blu}\h${_whi} \W ${_red}\\\$${_end} "
    PS2="${_blu}>>${_end} "
else
    PS1="${_gre}\u${_red}@${_blu}\h${_red} \w ${_whi}\\\$${_end} "
    PS2="${_blu}>>${_end} "
fi
export PS1 PS2
clip_prompt_if_its_super_long

_bashrc_prompt() {
    local status=$?
    case ${TERM:-} in
        xterm*|screen*|tmux*|rxvt*)
            printf '\033]0;Your command is my wish: %s\007' "${PWD##*/}" ;;
    esac
    history -a
    history -n
    return "$status"
}

# Exec aliases and Python shortcuts

# Probe options that vary between GNU, BSD, and BusyBox.
if command ls -d --color=auto --group-directories-first . >/dev/null 2>&1; then
    alias ls='ls -h --color=auto --group-directories-first'
elif is_mac; then
    alias ls='ls -GFh'
else
    alias ls='ls'
fi
alias l='ls -1'
alias ll='ls -al'
alias duh='du -hd0'
if command grep -P --color=auto --exclude-dir=.git '' <<< '' >/dev/null 2>&1; then
    alias grep='grep -P --color=auto --exclude-dir=.git --exclude="*.html" --exclude="*.ps" --exclude="*.pdf" --exclude-dir=__pycache__ --exclude="*.pyc"'
elif is_mac; then
    alias grep='grep -E --color'
else
    alias grep='grep -E'
fi
alias less='less -R'
alias lsof='lsof +c 15'
alias diff='diff -u'
if type -P wget-wrapper >/dev/null; then alias wget='wget-wrapper'; fi

# Use the same shortcuts in root rescue shells that lack sudo.
_bashrc_sudo() {
    if ((EUID == 0)); then
        command "$@"
    else
        command sudo "$@"
    fi
}
alias reboot='_bashrc_sudo reboot'
alias updatedb='_bashrc_sudo updatedb'
alias tcpdump='_bashrc_sudo tcpdump'
alias iftop='_bashrc_sudo iftop'
alias iotop='_bashrc_sudo iotop'
alias powertop='_bashrc_sudo powertop'
alias insmod='_bashrc_sudo insmod'
alias rmmod='_bashrc_sudo rmmod'
alias modprobe='_bashrc_sudo modprobe'
alias str='suspend-to-ram'

# fundamentals
if type -P vim >/dev/null; then
    alias v='vim -p'
    alias vr='vim -p README.md'
    alias vim='vim -p'
else
    alias v='"$EDITOR"'
    alias vr='"$EDITOR" README.md'
fi
alias x='exit'
alias d='_bashrc_sudo dmesg --color=always'
alias dn='dirname'
alias bn='basename'
alias e0='echo $?'
alias pn='ping -c 4 -i 0.2 google.com'
alias sv="_bashrc_sudo vim"
alias ta='tree -a'
if ! type -P ytdl >/dev/null && type -P yt-dlp >/dev/null; then alias ytdl='yt-dlp'; fi
alias y='ytdl'
alias yy='ytdl --extract-audio --audio-format=mp3 -o "%(title)s.%(ext)s"'
alias mvv='mv -v'
alias cpv='cp -v'
alias rmv='rm -v'
alias sm='synergy-share'
alias ud='updatedb'
alias rn='ranger'
alias b='popd'
alias pdf='xdg-open'

# download highest quality
## bv* = best video (any codec, any container)
## ba  = best audio
## /b  = fallback to best single-file format if merging isn't possible
alias Y='ytdl -f "bv*+ba/b"'

# python
_IPYTHON_ARGS=(
    --colors=Linux
    --nosep
    --no-banner
    --TerminalInteractiveShell.prompts_class=IPython.terminal.prompts.ClassicPrompts
    --TerminalInteractiveShell.highlight_matching_brackets=False
    --TerminalInteractiveShell.autoformatter=None
)

pip()       { python -m pip "$@"; }
pdb()       { python -m pdb "$@"; }
pytest()    { python -m pytest "$@"; }
py()        { python -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }

pip11()     { python3.11 -m pip "$@"; }
pdb11()     { python3.11 -m pdb "$@"; }
pytest11()  { python3.11 -m pytest "$@"; }
py11()      { python3.11 -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }

pip12()     { python3.12 -m pip "$@"; }
pdb12()     { python3.12 -m pdb "$@"; }
pytest12()  { python3.12 -m pytest "$@"; }
py12()      { python3.12 -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }

pip13()     { python3.13 -m pip "$@"; }
pdb13()     { python3.13 -m pdb "$@"; }
pytest13()  { python3.13 -m pytest "$@"; }
py13()      { python3.13 -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }

pip14()     { python3.14 -m pip "$@"; }
pdb14()     { python3.14 -m pdb "$@"; }
pytest14()  { python3.14 -m pytest "$@"; }
py14()      { python3.14 -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }

pip15()     { python3.15 -m pip "$@"; }
pdb15()     { python3.15 -m pdb "$@"; }
pytest15()  { python3.15 -m pytest "$@"; }
py15()      { python3.15 -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }

pip13t()    { python3.13t -m pip "$@"; }
pdb13t()    { python3.13t -m pdb "$@"; }
pytest13t() { python3.13t -m pytest "$@"; }
py13t()     { python3.13t -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }

pip14t()    { python3.14t -m pip "$@"; }
pdb14t()    { python3.14t -m pdb "$@"; }
pytest14t() { python3.14t -m pytest "$@"; }
py14t()     { python3.14t -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }

pip15t()    { python3.15t -m pip "$@"; }
pdb15t()    { python3.15t -m pdb "$@"; }
pytest15t() { python3.15t -m pytest "$@"; }
py15t()     { python3.15t -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }

alias 3='py13'
alias 4='py14'
alias 5='py15'
3t()        { python3.13t -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }
4t()        { python3.14t -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }
5t()        { python3.15t -m IPython "${_IPYTHON_ARGS[@]}" "$@"; }


# fundamentals: lower priority
alias po='acpi'
alias ds='date +%Y%m%d'
alias dl='date +%Y%m%d-%H%M%S'
alias dx="_bashrc_sudo dmesg -C"
alias update-grub='_bashrc_sudo grub-mkconfig -o /boot/grub/grub.cfg && sudo grub-install --efi-directory=/boot/efi --bootloader-id="grub"'
alias srm='srm -fllvz'
alias un7zip='7z x'

# our commands
alias fn='fixnames'
alias fns='fixnames -s'
alias fni='fixnames -i'
alias pd='prefix-date -i'
alias pds='prefix-date -i -s'
alias pdt='prefix-datetime -i'
alias ffc='ffmpeg-crop'
alias cl='clean'
alias cla='clean -a'

# config files
alias src='source "$HOME/.bashrc"'
alias brc='"$EDITOR" "$HOME/.bashrc" && source "$HOME/.bashrc"'
alias brce='cd -- "$EXEC" && "$EDITOR" "$EXEC/etc/bashrc" && source "$HOME/.bashrc"'
alias vsrcrc="$EDITOR ~/.config/Code/User/keybindings.json"
alias vrc="$EDITOR ~/.vimrc"
alias grc="$EDITOR ~/.config/ghostty/config"
alias cgrc="cat ~/.config/ghostty/config"
alias lrc='cd exec && $EDITOR etc/lord/AGENTS.md'

# general
alias xa='xargs'
alias xargsnewlines="xargs -d '\n'"
alias upper='tr a-z A-Z'
alias lower='tr A-Z a-z'
alias feh="feh -. -B black"
alias entropy='binwalk -EJ'
alias H='heisig'
alias B='bidi -c'
alias D='bidi -l'
alias S='sn'
alias M='mn'
alias BD='bidi'
alias P='pinyin'
alias ct='column -t'

# tmux
alias tm='tmux'
alias tma='tmux attach'
alias tmd='tmux detach'
alias tmlk='tmux list-keys'

# debian
if ((EUID != 0)) && type -P sudo >/dev/null; then alias apt='sudo apt'; fi
alias saa='_bashrc_sudo apt autoremove'
alias sau='_bashrc_sudo apt update && sudo apt upgrade'

# arch
if ((EUID != 0)) && type -P sudo >/dev/null; then alias pacman='sudo pacman --color auto'; fi
alias pacaur="pacaur --color auto"
alias pacclean='pacman -Rs $(pacman -Qdtq)'

# gentoo
if ((EUID != 0)) && type -P sudo >/dev/null; then alias emerge='sudo emerge'; fi
alias epmc='_bashrc_sudo vim /etc/portage/make.conf'
alias eppu='_bashrc_sudo vim /etc/portage/package.use'
alias eppm='_bashrc_sudo vim /etc/portage/package.mask'
alias eppum='_bashrc_sudo vim /etc/portage/package.unmask'
alias eppl='_bashrc_sudo vim /etc/portage/package.license'
alias eppak='_bashrc_sudo vim /etc/portage/package.accept_keywords'

# systemd
alias ss="_bashrc_sudo systemctl"
alias sss="_bashrc_sudo systemctl start"
alias ssS="_bashrc_sudo systemctl stop"
alias sst="_bashrc_sudo systemctl status"
alias ssr="_bashrc_sudo systemctl restart"
alias sse="_bashrc_sudo systemctl enable"
alias ssd="_bashrc_sudo systemctl disable"
alias ssia="_bashrc_sudo systemctl is-active"
alias ssie="_bashrc_sudo systemctl is-enabled"
alias ssdrl='_bashrc_sudo systemctl daemon-reload'
alias ssrnm='_bashrc_sudo systemctl restart NetworkManager'
alias ssrldm='_bashrc_sudo systemctl restart lightdm'

# Directory picker

# cds
_cds_browse() (
    local work view path dir name chosen count=0
    command -v ranger >/dev/null || { printf 'cds: ranger is required\n' >&2; exit 1; }
    work=$(mktemp -d /tmp/cds.XXXXXXXX) || exit
    trap 'find "$work" -depth -delete' EXIT
    view=$work/dirs
    mkdir -- "$view" || exit

    while IFS= read -r path || [[ -n $path ]]; do
        [[ -n $path && -d $path ]] || continue
        dir=$(CDPATH= builtin cd -P -- "$path" && builtin pwd -P) || continue
        # Number the links so directories with the same name remain distinct.
        printf -v name '%04d %s' "$((++count))" "${dir##*/}"
        ln -s -- "$dir" "$view/$name" || exit
    done
    ((count)) || { printf 'cds: no directories on stdin\n' >&2; exit 1; }

    # Ranger needs the terminal after the directory list has consumed stdin.
    command ranger --clean --show-only-dirs --choosedir="$work/choice" \
        --cmd='map <CR> chain move right=1; quit' \
        --cmd="map Q chain cd $view; quit" \
        --cmd='echo Enter selects. Left and Right browse. q uses this directory. Q cancels.' \
        "$view" </dev/tty >/dev/tty || exit
    [[ -s $work/choice ]] || exit 0
    IFS= read -r chosen <"$work/choice" || :
    [[ -d $chosen && ! $chosen -ef $view && ! $chosen -ef $work ]] || exit 0
    CDPATH= builtin cd -P -- "$chosen" && builtin pwd -P
)

_cds_apply() {
    local status=$? chosen
    if [[ -f $_cds_pending && -O $_cds_pending && ! -L $_cds_pending ]]; then
        IFS= read -r -d '' chosen <"$_cds_pending" || chosen=
        unlink -- "$_cds_pending"
        [[ -z $chosen ]] || builtin cd -- "$chosen"
    fi
    return "$status"
}

cds() {
    local chosen staging
    if [[ ${1-} == --help || -t 0 ]]; then
        printf '%s\n' 'Usage: directory-list | cds' \
            'Left and Right browse. Enter selects the highlighted directory.' \
            'q selects the current directory. Q cancels.'
        return
    fi
    chosen=$(_cds_browse) || return
    [[ -n $chosen ]] || return 0
    if [[ $BASHPID == "${_cds_parent:-$BASHPID}" ]]; then
        builtin cd -- "$chosen"
    else
        # Bash runs the last command of a pipeline in a child. Let the next
        # prompt apply the selection in the interactive parent.
        staging=$(mktemp "${_cds_pending}.XXXXXXXX") || return
        if ! (printf '%s\0' "$chosen" >"$staging" &&
            mv -T -- "$staging" "$_cds_pending"); then
            [[ ! -e $staging ]] || unlink -- "$staging"
            return 1
        fi
    fi
}


if [[ ${_cds_parent-} != "$BASHPID" ]]; then
    _cds_parent=$BASHPID
    _cds_pending=${TMPDIR:-/tmp}/.cds-choice.$BASHPID.$RANDOM.$RANDOM
fi
# Bash 4 runs only the first element of PROMPT_COMMAND.
case ";${PROMPT_COMMAND[0]-};" in
    *';_cds_apply;_bashrc_prompt;'*) ;;
    *) PROMPT_COMMAND[0]="_cds_apply;_bashrc_prompt${PROMPT_COMMAND[0]:+;${PROMPT_COMMAND[0]}}" ;;
esac

alias de='cd -- "$DESKTOP" && clear'
alias cdb='cd ./bin'
alias cdk='cd /usr/src/linux'
alias L='with'

# Git aliases and Readline settings

alias gs='git status'
alias gb='git branch'
alias gba='git branch --all'
alias gp='git pull'
alias gpp='git push'
alias gd='git diff'
alias gds='git diff --staged'
alias gl='git log'
alias gla='git log --all --graph --decorate'
alias ga='git add .'
alias gap='git add --patch .'
alias gac='git add . && git commit'
alias gacm='git add . && git commit -m'
alias gaca='git add . && git commit --amend'
alias gacan='git add . && git commit --amend --no-edit'
alias gc='git commit'
alias gcm='git commit -m'
alias gca='git commit --amend'
alias gcan='git commit --amend --no-edit'
alias grs='git remote show'
alias grso='git remote show origin'
alias grsu='git remote show upstream'
alias gaita='git add --intent-to-add .'
alias grhh='git reset --hard HEAD'
alias gsm='git switch master 2> /dev/null || git switch main'

alias gg='git add . && git commit && git remote show origin &>/dev/null && git pull && git push'
#alias gg='git add . && git commit && git remote show origin &>/dev/null && git pull'
#alias ggg='git add . && git commit && git remote show origin &>/dev/null && git pull && git push'

# gits
alias ggs='gits status'
alias ggb='gits branch'
alias ggp='gits pull'
alias ggd='gits diff'
alias ggl='gits log'
alias gga='gits add .'
alias ggc='gits commit'
alias ggg='gits add . && gits commit && gits pull && gits push'

# ctags
alias tags="universal-ctags -f .git/tags --recurse --tag-relative=yes --fields=+l --extras=+q --kinds-all=* --exclude=.git --exclude=.direnv --exclude='result*'"

# readline
type bind &>/dev/null && {
    # this makes C-o kill everything to the following whitespace,
    # like how C-w kills everything to the previous whitespace.
    bind '"\C-o": "\C-]\ \C-f\C-w"'

    # this makes alt+j and alt+k move backward and forward on space-delimited words.
    bind '"\ej":shell-backward-word'
    bind '"\ek":shell-forward-word'
}

# Exec shell functions

reset_IFS() {
    # This is one of the few things in bash that can be done
    # in seemingly only ONE way, and that way is obscure as fuck
    IFS=$' \t\n'
}

reterm() {
    source "$HOME/.bashrc" || return
    exec "${TERMINAL:?set TERMINAL to your terminal command}" --working-directory="$PWD" --maximize
}

cddn() {
    # cddn: cd dirname
    pushd "$(dirname "$1")" >/dev/null;
}

chx() {
    # chmod as user || as root if needed
    chmod +x "$@" 2>/dev/null || _bashrc_sudo chmod +x "$@";
}

enter() {
    # enter a directory, creating it if necessary
    [[ -z "$1" ]] && echo "usage: ${FUNCNAME} <new-dir>" && return
    mkdir -pv "$1" && pushd "$1" 2>/dev/null
}

vx() {
    for f in "$@"; do
        touch "$f" && chmod +x "$f"
    done
    vim -p "$@"
}

unixjoke() {
    # classic
    cat << "EOF"
    unzip; strip; touch; grep;
    finger; mount; fsck;
    more; yes; umount; sleep;
EOF
}

field() {
    awk "{print \$$1}"
}

# convert
jpg() { for f in $(ls | grep -P '\.(webp|avif|gif)$'); do magick "$f" "${f%.*}.jpg" && rm "$f"; done; }
png() { for f in $(ls | grep -P '\.(webp|avif|gif)$'); do magick "$f" "${f%.*}.png" && rm "$f"; done; }

# copy to desktop
cpdt() {
    cp -v "$@" ~/Desktop
}

ff() {
    if type -P rg >/dev/null; then
        rg --files "$@"
    else
        if (($# == 0)); then set -- .; fi
        find "$@" -name .git -prune -o -type f -print
    fi
}

eff() {
    local paths=()
    mapfile -t paths < <(ff "$@")
    if ((${#paths[@]})); then "$EDITOR" "${paths[@]}"; fi
}

hashes() {
    local repo
    repo=$(git remote get-url origin) || return
    repo=${repo#https://github.com/}
    repo=${repo%.git}
    nix-prefetch-github --nix "${repo%%/*}" "${repo#*/}"
}

# Nix shortcuts

if [[ -f /etc/NIXOS ]]; then
    alias locate='sudo plocate'
fi

if [[ -e "$HOME/.nix-profile/bin" ]]; then
    add_to_path "$HOME/.nix-profile/bin"
fi

nrb() {
    if [[ -f /etc/NIXOS ]]; then
	    sudo nixos-rebuild --print-build-logs switch --flake .#$(hostname)
    else
        _bashrc_sudo nixos-rebuild switch
    fi
}

nixos_rebuild_switch() { _bashrc_sudo nixos-rebuild switch; }
nixos_rebuild_repl() { _bashrc_sudo nixos-rebuild repl; }
nixos_edit_config() { _bashrc_sudo $EDITOR /etc/nixos/configuration.nix; }
nix_edit_config() { $EDITOR "$HOME/.config/nix/nix.conf"; }
nix_derivation_show() { nix derivation show "$1" | jq; }
nix_find() { find "/nix/store" -type f | grep -P "$1"; }
nix_flake_show() { nix flake show; }
nix_profile_list() { nix profile list; }
nix_profile_remove() { nix profile remove "$1"; }
nix_search() { nix search nixpkgs "$1"; }
nix_which() { nix path-info "${2:-nixpkgs}#${1}"; }
nix_get_nixos_install_tools() { nix profile add "nixpkgs#nixos-install-tools"; }
nixos_rebuild_boot() { nixos-rebuild boot --flake ".#$(hostname)"; }
nixos_list_generations() { nix-env --list-generations --profile /nix/var/nix/profiles/system; }
nixos_delete_generations() { _bashrc_sudo nix-env -p /nix/var/nix/profiles/system --delete-generations +${1:-2}; }

alias nn="cat /etc/nixos/configuration.nix"
alias nw="nix_which"
alias ns="nix --quiet --quiet search nixpkgs"
alias npl="nix profile list"
alias npr="nix profile remove"
alias nrcp="_bashrc_sudo $EDITOR /etc/nixos/python.nix"
alias nrr="_bashrc_sudo nixos-rebuild repl"
alias nfu="nix flake update && git add . && git commit"
alias nr="nix repl --expr 'let pkgs = import <nixpkgs> {}; in pkgs'" # tab complete on nixpkgs
alias nrc='cd nix && $EDITOR -p configuration.nix'
alias nrcf='cd nix && $EDITOR -p flake.nix'
alias cdh='cd -- "$HOME/.config/home-manager"'
alias hms="ensure_in home-manager && home-manager switch"
alias ms="ensure_in nix && make system"
alias mh="ensure_in nix && make home"

# Exec completions

export PYTHONDONTWRITEBYTECODE=1
export GIT_COMPLETION_SHOW_ALL_COMMANDS=1
shopt -s progcomp_alias 2>/dev/null || :

# exec/lib/bash/git-objects.sh

# Git calls a directory a tree and a file a blob.

git_id() {
    "${git_command:-git}" rev-parse --verify -q --end-of-options "$1" 2>/dev/null
}

git_revision() {
    local ref=$1
    [[ $ref && $ref != /* && $ref != . && $ref != ./* && $ref != .. && $ref != ../* ]] || return 1
    if [[ $tags ]]; then
        git_id "refs/tags/$ref" && return
    fi
    git_id "refs/heads/$ref" || git_id "$ref"
}

# Bash's idea of a relative pathname, measured from the root of the worktree.
git_path() {
    local path=$1 root prefix part result=
    prefix=$("${git_command:-git}" rev-parse --show-prefix 2>/dev/null) || return
    if [[ $path == /* ]]; then
        root=$("${git_command:-git}" rev-parse --show-toplevel 2>/dev/null) || return
        case $path in
            "$root") path= ;;
            "${root%/}/"*) path=${path#"${root%/}/"} ;;
            *) return 1 ;;
        esac
    else
        path=$prefix$path
    fi
    while [[ $path ]]; do
        part=${path%%/*}
        if [[ $path == */* ]]; then path=${path#*/}; else path=; fi
        case $part in
            ''|.) ;;
            ..) [[ $result ]] || return 1; result=${result%/*} ;;
            *) result+=/$part ;;
        esac
    done
    printf '%s\n' "${result#/}"
}

git_object_type() {
    kind=$("${git_command:-git}" cat-file -t "$object" 2>/dev/null) || return
    if [[ $kind == tag ]]; then
        object=$(git_id "$object^{}") || return
        kind=$("${git_command:-git}" cat-file -t "$object" 2>/dev/null) || return
    fi
    if [[ $kind == commit ]]; then
        object=$(git_id "$object^{tree}") || return
        kind=tree
    fi
    [[ $kind == tree || $kind == blob ]]
}

git_object_at() {
    # A trailing slash means directory.
    local tree=$1 path=$2
    object=$(git_id "$tree:${path%/}") && git_object_type || return
    [[ $path != */ || $kind == tree ]] || return
    object_parent=$tree object_path=${path%/}
}

git_object() {
    local arg=$1 ref path tree head_path
    object_parent= object_path=
    if [[ $arg == *:* && $arg != /* && $arg != ./* && $arg != ../* ]]; then
        ref=${arg%%:*}
        path=${arg#*:}
        if [[ $ref ]]; then
            if tree=$(git_revision "$ref"); then
                git_object_at "$tree" "$path"
                return
            fi
        else
            object=$(git_id "$arg") && git_object_type && return
        fi
    fi
    if object=$(git_revision "${arg%/}") && git_object_type &&
        [[ $arg != */ || $kind == tree ]]; then
        return
    fi
    if [[ $arg != /* && $arg != ./* && $arg != ../* ]]; then
        ref=${arg%/}
        while [[ $ref == */* ]]; do
            ref=${ref%/*}
            path=${arg#"$ref/"}
            if tree=$(git_revision "$ref"); then
                git_object_at "$tree" "$path"
                return
            fi
        done
    fi
    # Keep a trailing newline in a filename through command substitution.
    head_path=$(git_path "$arg" && printf .) || return
    head_path=${head_path%$'\n.'}
    git_object_at HEAD "$head_path" && [[ $arg != */ || $kind == tree ]]
}

# One record is either a quoted argument or four words from xargs.
git_operand() {
    local record='^[0-7]{6}[[:blank:]]+(blob|tree|commit)[[:blank:]]+([0-9a-f]{40}|[0-9a-f]{64})([[:blank:]]|$)'
    local hash='^([0-9a-f]{40}|[0-9a-f]{64})$'
    operand=$1
    consumed=1
    if [[ $1 =~ $record ]]; then
        operand=${BASH_REMATCH[2]}
    elif [[ $# -ge 4 && $1 =~ ^[0-7]{6}$ && $2 == @(blob|tree|commit) && $3 =~ $hash ]]; then
        operand=$3
        consumed=4
    fi
}

git_record() {
    local path=$2
    case $path in
        *$'\n'*|*$'\r'*) printf -v path '%q' "$path" ;;
    esac
    case $path in
        *[![:alnum:]_./:+,=@%-]*)
            # A single xargs word, even when the name contains quotes.
            path="'${path//\'/\'\\\'\'}'"
            ;;
    esac
    printf '%s\t%s\n' "$1" "$path"
}

git_object_error() {
    printf '%s: %s: expected %s\n' "${0##*/}" "$1" "$2" >&2
}

# Identify grep options that take a value, including -inA2 and --file=PATH.
git_grip_option() {
    local opt=$1 letter
    grep_arg= grep_prefix= grep_value=
    case $opt in
        --*)
            case ${opt%%=*} in
                --regexp) grep_arg=pattern ;;
                --file) grep_arg=file ;;
                --exclude-from) grep_arg=path ;;
                --after-context|--before-context|--binary-files|--context|--devices|--directories|--exclude|--exclude-dir|--group-separator|--include|--label|--max-count)
                    grep_arg=value ;;
            esac
            if [[ $opt == *=* ]]; then
                grep_prefix=${opt%%=*}=
                grep_value=${opt#*=}
            fi
            ;;
        -?*)
            for ((letter=1; letter<${#opt}; letter++)); do
                case ${opt:letter:1} in
                    e) grep_arg=pattern ;;
                    f) grep_arg=file ;;
                    [ABCDdm]) grep_arg=value ;;
                    *) continue ;;
                esac
                if ((letter+1 < ${#opt})); then
                    grep_prefix=${opt:0:letter+1}
                    grep_value=${opt:letter+1}
                fi
                break
            done
            ;;
    esac
    return 0
}

# exec/lib/bash/completions/git-objects.sh

# Git's completion dispatch calls _git_<command> for external commands too.

_git_ls()   { _git_objects_complete ls; }
_git_cat()  { _git_objects_complete cat; }
_git_find() { _git_objects_complete find; }
_git_grip() { _git_objects_complete grip; }

_git_objects_add() {
    local candidate=$1 existing
    [[ $candidate == "$word"* ]] || return 0
    candidate=${candidate#"$trim"}
    for existing in "${COMPREPLY[@]}"; do
        [[ $candidate == "$existing" ]] && return 0
    done
    COMPREPLY+=("$candidate")
}

_git_objects_refs() {
    local ref type peeled
    local namespaces=(refs/heads) strip=refs/heads/
    if [[ $word == refs/* ]]; then
        namespaces=(refs/heads refs/remotes refs/tags)
        strip=
    elif [[ $tags ]]; then
        namespaces=(refs/tags)
        strip=refs/tags/
    elif [[ $word == */* ]]; then
        namespaces+=(refs/remotes)
    fi
    [[ $tags || $word == */* ]] || _git_objects_add HEAD/
    while IFS=$'\t' read -r ref type peeled; do
        ref=${ref#"$strip"}
        if [[ $strip == refs/heads/ ]]; then ref=${ref#refs/remotes/}; fi
        case ${peeled:-$type} in
            blob) [[ $tool == ls ]] || _git_objects_add "$ref" ;;
            commit|tree|tag) _git_objects_add "$ref/" ;;
        esac
    done < <("$git_command" for-each-ref --format='%(refname)%09%(objecttype)%09%(*objecttype)' "${namespaces[@]}" 2>/dev/null)
}

_git_objects_entries() {
    local entry mode type hash path
    while IFS= read -r -d '' entry; do
        read -r mode type hash <<< "${entry%%$'\t'*}"
        path=${entry#*$'\t'}
        case $type in
            tree) _git_objects_add "$parent$path/" ;;
            blob) [[ $tool == ls ]] || _git_objects_add "$parent$path" ;;
        esac
        if [[ $want_hashes && $type == @(blob|tree) ]] &&
            [[ $tool != ls || $type == tree ]] && [[ $tool != cat || $type == blob ]]; then
            _git_objects_add "$hash"
        fi
    done < <("$git_command" ls-tree --full-tree -z "$object" 2>/dev/null)
}

_git_objects_files() {
    local i path CDPATH=
    if [[ $git_command == __git && ${__git_C_args[*]:-} ]]; then
        for ((i=1; i<${#__git_C_args[@]}; i+=2)); do
            [[ ! ${__git_C_args[i]} ]] || builtin cd -- "${__git_C_args[i]}" 2>/dev/null || return
        done
    fi
    while IFS= read -r path; do
        [[ ! -d $path ]] || path=${path%/}/
        printf '%s\n' "$path"
    done < <(compgen -f -- "$word")
}

_git_objects_paths() {
    local parent= spec=. object kind object_parent object_path path hash type want_hashes=
    [[ $word == +([0-9a-f]) ]] && want_hashes=1
    case $word in
        */*) parent=${word%/*}/; spec=$parent ;;
        *:*) parent=${word%%:*}:; spec=$parent ;;
    esac
    [[ $spec == '~/'* ]] && spec=$HOME/${spec#\~/}

    if [[ $tool == grip ]]; then
        while IFS= read -r path; do
            _git_objects_add "$path"
        done < <(_git_objects_files)
    fi

    if [[ $word != /* && $word != ./* && $word != ../* && $word != *:* ]]; then
        _git_objects_refs
    fi
    if git_object "$spec" && [[ $kind == tree ]]; then
        _git_objects_entries
    fi
    if [[ $anchor && $word != /* && $word != *:* ]] &&
        git_object_at "$anchor" "$parent" && [[ $kind == tree ]]; then
        _git_objects_entries
    fi
    if [[ $want_hashes && ${#word} -ge 4 ]]; then
        while read -r hash type; do
            case $type in
                tree) [[ $tool == cat ]] || _git_objects_add "$hash" ;;
                blob) [[ $tool == ls ]] || _git_objects_add "$hash" ;;
            esac
        done < <("$git_command" rev-parse --disambiguate="$word" 2>/dev/null |
                 "$git_command" cat-file --batch-check='%(objectname) %(objecttype)' 2>/dev/null)
    fi
}

_git_objects_complete() {
    local tool=$1 git_command=git word arg trim= i start
    local tags= options=1 pending= pattern= anchor= first= count=0
    local grep_arg grep_prefix grep_value dequoted_word choices=

    if [[ ${__git_cmd_idx:-0} -gt 0 ]]; then
        git_command=__git
        start=$((__git_cmd_idx+1))
    else
        local words=("${COMP_WORDS[@]}") cword=$COMP_CWORD cur=${COMP_WORDS[COMP_CWORD]}
        if declare -F _get_comp_words_by_ref >/dev/null; then
            _get_comp_words_by_ref -n =: cur words cword
        fi
        start=1
    fi
    word=$cur
    if declare -F __git_dequote >/dev/null; then
        __git_dequote "$word"
        word=$dequoted_word
    fi
    COMPREPLY=()
    compopt +o default +o bashdefault +o nospace -o filenames 2>/dev/null || :

    for ((i=start; i<cword; i++)); do
        arg=${words[i]}
        if [[ $pending ]]; then pending=; continue; fi
        if [[ $options ]]; then
            case $arg in
                -t|--tags) tags=1; continue ;;
                --) options=; continue ;;
            esac
            case $tool in
                find)
                    case $arg in
                        -type|-name|-iname|-path|-ipath|-maxdepth|-mindepth) pending=$arg ;;
                    esac ;;
                grip)
                    if [[ $arg == -?* ]]; then
                        git_grip_option "$arg"
                        case $grep_arg in pattern|file) pattern=1 ;; esac
                        if [[ ! $grep_prefix ]]; then pending=$grep_arg; fi
                        continue
                    fi ;;
            esac
        fi
        if [[ $tool == grip ]]; then
            pattern=1
            [[ ${POSIXLY_CORRECT+x} ]] && options=
        elif [[ $arg != -* || ! $options ]]; then
            ((count++))
            [[ $first ]] || first=$arg
            [[ $tool == @(ls|cat) ]] && options=
        fi
    done

    if [[ $options && ! $pending && $word == -* ]]; then
        case $tool in
            ls) choices='-R --recursive' ;;
            find) choices='-type -name -iname -path -ipath -maxdepth -mindepth -print' ;;
            grip)
                git_grip_option "$word"
                if [[ $grep_prefix ]]; then
                    [[ $grep_arg == @(file|path) ]] || return
                    pending=file
                    word=$grep_value
                else
                    choices='-e -f -i -v -n -l -L -c -q -F -E -P -r -R -A -B -C -H -h --color --include --exclude --exclude-dir --file= --regexp='
                fi ;;
        esac
        if [[ ! $pending ]]; then
            for arg in -t --tags -h --help $choices; do _git_objects_add "$arg"; done
            return
        fi
    fi

    case $pending in
        -type)
            for arg in f d; do _git_objects_add "$arg"; done
            return ;;
        file|path)
            # A short option and its attached value are one readline word.
            if [[ $grep_prefix != *= ]]; then
                local attached=${grep_prefix:-}
            fi ;;
        '') [[ $tool != grip || $pattern ]] || return ;;
        *) return ;;
    esac

    if [[ $tool == @(ls|cat) && $count == 1 ]]; then
        if declare -F __git_dequote >/dev/null; then
            __git_dequote "$first"
            first=$dequoted_word
        fi
        anchor=$(git_revision "$first")
    fi
    if [[ $word == *:* && $COMP_WORDBREAKS == *:* ]]; then trim=${word%:*}:; fi
    if [[ $word == *=* && $COMP_WORDBREAKS == *=* && ${word##*=} != *:* ]]; then trim=${word%=*}=; fi
    _git_objects_paths
    if [[ ${attached:-} && ! $trim ]]; then
        for i in "${!COMPREPLY[@]}"; do COMPREPLY[i]=$attached${COMPREPLY[i]}; done
    fi
    if ((${#COMPREPLY[@]} == 1)) && [[ ${COMPREPLY[0]} == */ ]]; then
        compopt -o nospace 2>/dev/null || :
    fi
    return 0
}

_bashrc_complete -F _git_ls git-ls
_bashrc_complete -F _git_cat git-cat
_bashrc_complete -F _git_find git-find
_bashrc_complete -F _git_grip git-grip

# Basic Git completion for a host without Git's completion scripts.
_bashrc_git_commands() {
    local current=$1 candidate
    shift
    while IFS= read -r candidate; do
        [[ $candidate == "$current"* ]] && COMPREPLY+=("$candidate")
    done < <(command git "$@" --list-cmds=list-mainporcelain,others,alias 2>/dev/null)
    return 0
}

_bashrc_git_complete() {
    local current=${COMP_WORDS[COMP_CWORD]} subcommand=${COMP_WORDS[1]-} ref
    COMPREPLY=()
    if ((COMP_CWORD == 1)); then
        _bashrc_git_commands "$current"
        return
    fi
    case $subcommand in
        ls|cat|find|grip) "_git_$subcommand" ;;
        branch|checkout|diff|log|merge|rebase|reset|restore|show|switch)
            while IFS= read -r ref; do
                [[ $ref == "$current"* ]] && COMPREPLY+=("$ref")
            done < <(command git for-each-ref --format='%(refname:short)' \
                refs/heads refs/remotes refs/tags 2>/dev/null) ;;
    esac
    return 0
}
if ! declare -F __git_main >/dev/null; then
    _bashrc_complete -o bashdefault -o default -F _bashrc_git_complete git
fi

# exec/lib/bash/project-completion.sh

# Shared completion for options that select projects before passing arguments on.
_project_completion_unquote() {
    local -a REPLY
    if declare -F _comp_dequote >/dev/null && _comp_dequote "$1"; then
        path=${REPLY[0]}
    else
        path=${1#\"}
        path=${path%\"}
        path=${path//\\ / }
        [[ $path != '~/'* ]] || path=$HOME/${path#\~/}
    fi
}

_project_completion_dirs() {
    local current=$1 base=$2 prefix=$3 exclusion=$4 path trim= match suffix=/ CDPATH=
    local literal='^[[:alnum:]_ /-]*$'
    _project_completion_unquote "$current"
    [[ $current != '~/'* ]] || path="~/${path#"$HOME"/}"
    if [[ $COMP_WORDBREAKS == *:* && $path == *:* ]]; then
        trim=${path%:*}:
        prefix=
    fi
    if [[ $exclusion ]]; then
        # Offer literal regex fragments without extending a typed pattern.
        suffix=
        compopt +o bashdefault +o default +o filenames +o nospace 2>/dev/null || :
        [[ $path =~ $literal ]] || return 0
    else
        compopt +o bashdefault +o default -o filenames -o nospace 2>/dev/null || :
    fi
    while IFS= read -r match; do
        match=${match#"$trim"}
        if [[ $exclusion ]]; then
            [[ $match =~ $literal ]] || continue
            printf -v match '%q' "$match"
        fi
        COMPREPLY+=("$prefix$match$suffix")
    done < <(builtin cd -- "$base" 2>/dev/null && compgen -d -- "$path")
}

_project_completion_value() {
    local option=$1 value=$2 root=$3 prefix=$4 complete_target=$5
    case $option in
        -C|--directory) _project_completion_dirs "$value" . "$prefix" "" ;;
        -x|--exclude) _project_completion_dirs "$value" "$root" "$prefix" 1 ;;
        -i|--if) "$complete_target" "$root" "$value" "$prefix" "" ;;
    esac
}

_project_complete() {
    local complete_args=$1 complete_target=$2 short_flags=$3 short_values=$4
    local long_flags="--list --physical --verbose --dry-run --help $5"
    local long_values='--directory --exclude'
    [[ ! $complete_target ]] || long_values+=' --if'
    local short_with_value="^(-[$short_flags]*)([$short_values])(.*)$"
    local short_switches="^-[$short_flags]+$"
    local cur=${COMP_WORDS[COMP_CWORD]} prev cword=$COMP_CWORD
    local words=("${COMP_WORDS[@]}")
    local base=. pending= options=1 prefix= i word path value
    local flags="$long_flags $long_values --" shorts=$short_flags$short_values
    COMPREPLY=()
    if declare -F _get_comp_words_by_ref >/dev/null; then
        _get_comp_words_by_ref -n =: cur prev words cword
    fi
    for ((i=1; i<cword; i++)); do
        word=${words[i]}
        if [[ $pending ]]; then
            [[ $word != = || $pending != --* ]] || continue
            if [[ $pending == -C || $pending == --directory ]]; then
                _project_completion_unquote "$word"
                base=$path
            fi
            pending=
        elif [[ $word == --help ]]; then
            return 0
        elif [[ $word == -- ]]; then
            options=
            ((i++))
            break
        elif [[ " $long_flags " == *" $word "* || $word =~ $short_switches ]]; then
            if [[ $word != --* && $word == *h* ]]; then
                return 0
            fi
        elif [[ " $long_values " == *" ${word%%=*} "* ]]; then
            if [[ $word == *=* ]]; then
                if [[ $word == --directory=* ]]; then
                    _project_completion_unquote "${word#*=}"
                    base=$path
                fi
            else
                pending=$word
            fi
        elif [[ $word =~ $short_with_value ]]; then
            [[ ${BASH_REMATCH[1]} != *h* ]] || return 0
            pending=-${BASH_REMATCH[2]}
            value=${BASH_REMATCH[3]}
            if [[ $value ]]; then
                if [[ $pending == -C ]]; then
                    _project_completion_unquote "$value"
                    base=$path
                fi
                pending=
            fi
        else
            break
        fi
    done
    if [[ $pending ]]; then
        value=$cur
        [[ $pending != --* ]] || value=${value#=}
        _project_completion_value "$pending" "$value" "$base" "" "$complete_target"
        return 0
    fi
    if ((i == cword)) && [[ $options ]]; then
        if [[ $cur =~ $short_with_value ]]; then
            [[ ${BASH_REMATCH[1]} != *h* ]] || return 0
            prefix=${BASH_REMATCH[1]}${BASH_REMATCH[2]}
            _project_completion_value "-${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}" "$base" "$prefix" "$complete_target"
            return 0
        fi
        if [[ $cur =~ $short_switches ]]; then
            COMPREPLY=("$cur")
            return 0
        fi
        if [[ $cur == --*=* && " $long_values " == *" ${cur%%=*} "* ]]; then
            [[ $COMP_WORDBREAKS == *=* ]] || prefix=${cur%%=*}=
            _project_completion_value "${cur%%=*}" "${cur#*=}" "$base" "$prefix" "$complete_target"
            return 0
        fi
        if [[ $cur == -* ]]; then
            for ((word=0; word<${#shorts}; word++)); do
                flags+=" -${shorts:word:1}"
            done
            mapfile -t COMPREPLY < <(compgen -W "$flags" -- "$cur")
            if (("${#COMPREPLY[@]}")); then return 0; fi
        fi
    fi
    "$complete_args" "$base" "$i" "$options"
}

# exec/lib/bash/completions/gits.sh

# Complete project options before handing off to the normal Git completer.

_gits_complete_args() {
    local base=$1 index=$2 git_args=()
    [[ $base == . ]] || git_args=(-C "$base")
    if declare -F __git_main >/dev/null; then
        words=(git "${git_args[@]}" "${words[@]:index}")
        cword=$((cword - index + ${#git_args[@]} + 1))
        prev=${words[cword-1]}
        compopt -o nospace 2>/dev/null || :
        __git_main
    elif ((index == cword)); then
        _bashrc_git_commands "$cur" "${git_args[@]}"
    fi
    return 0
}

_gits_complete() {
    _project_complete _gits_complete_args "" lPrgdcaupvnh Cx \
        '--red --green --dirty --changed --ahead --unpushed --pushed'
}

_bashrc_complete -o bashdefault -o default -F _gits_complete gits

# exec/lib/bash/completions/makes.sh

# Complete targets from the selected Makefile without running make.

_makes_complete_targets() {
    local base=$1 current=$2 prefix=$3 builtins=$4 file target
    if [[ $builtins ]]; then
        for target in make tab; do
            [[ $target == "$current"* ]] && COMPREPLY+=("$target")
        done
    fi
    for file in "$base"/GNUmakefile "$base"/makefile "$base"/Makefile; do
        [[ -f $file && -r $file ]] || continue
        while IFS= read -r target; do
            [[ $target == "$current"* ]] || continue
            [[ ! $builtins || ( $target != make && $target != tab ) ]] || continue
            COMPREPLY+=("$prefix$target")
        done < <(awk '
            /^\t/ { next }
            {
                sub(/[[:space:]]*#.*/, "")
                sub(/^[[:space:]]*/, "")
                if (!match($0, /:/) || substr($0, RSTART + 1) ~ /^:*=/)
                    next
                targets = substr($0, 1, RSTART - 1)
                if (targets == ".PHONY") {
                    targets = substr($0, RSTART + 1)
                    sub(/^[[:space:]]*/, "", targets)
                }
                if (targets ~ /[=$%]/ || targets ~ /^(include|-include|sinclude)[[:space:]]/)
                    next
                count = split(targets, names, /[[:space:]]+/)
                for (i = 1; i <= count; i++) {
                    target = names[i]
                    if (target ~ /^[[:alnum:]_][[:alnum:]_+./-]*$/ && !seen[target]++)
                        print target
                }
            }
        ' "$file")
        break
    done
}

_makes_complete_args() {
    local base=$1 index=$2 options=$3 builtins=
    if ((index == cword)) && [[ $options ]]; then
        builtins=1
    fi
    _makes_complete_targets "$base" "$cur" "" "$builtins"
}

_makes_complete() {
    _project_complete _makes_complete_args _makes_complete_targets lPvnh Cxi "--open"
}

_bashrc_complete -o bashdefault -o default -F _makes_complete makes

_bashrc_make_complete() {
    COMPREPLY=()
    _makes_complete_targets . "$2" '' ''
}
_bashrc_complete -o default -F _bashrc_make_complete make m

# Completion for our

_bashrc_complete_our() {
    COMPREPLY=()
    command -v our >/dev/null 2>&1 || return 0
    local item prefix=${COMP_WORDS[COMP_CWORD]}
    while IFS= read -r item; do
        [[ $item == "$prefix"* ]] && COMPREPLY+=("$item")
    done < <(our --list)
    return 0
}
_bashrc_complete -F _bashrc_complete_our our

# exec/lib/bash/completions/shell_functions.sh

# bash completion for shell functions that should
# complete with command names
_bashrc_complete -A command w
_bashrc_complete -A command ew
_bashrc_complete -A command cw
_bashrc_complete -A command gw
_bashrc_complete -A command rw
_bashrc_complete -A command lddw
_bashrc_complete -A command cpw

# Exec convenience functions

bunsay() {
    cowsay -f bunny "$@"
}

fl() {
    fold -s -w 72 "$@"
}

flx() {
    fold -s -w 72 "$@" | xc
}


if [[ -d $HOME/src/lord/bin ]]; then add_to_path "$HOME/src/lord/bin"; fi

cdd() {
    local path
    path=$(CDPATH= builtin cd -P -- "${1:-.}" && builtin pwd -P) || return
    pushd -- "$path" >/dev/null
}

# personal/etc/bashrc

export PERSONAL="${PERSONAL:-$HOME/src/personal}"

export DESKTOP="$HOME/Desktop"
export SRC="${HOME}/src"
export GIT="${HOME}/git"
export PIN="${HOME}/pin"
export TEMPLATES="${HOME}/Templates"

export STUFF="$DESKTOP/stuff"
export DROPBOX="${STUFF}/Dropbox"
export OBSIDIAN="${HOME}/obsidian"
export IH="${STUFF}/ih"
export BOOKS="${STUFF}/books"
export CODE="${STUFF}/code"
export LEAN="${CODE}/lean"
export GITHUB='https://github.com/notarealdeveloper'

files+=(
    [bashrc/personal]="${PERSONAL}/etc/bashrc"
)

dirs+=(

    [personal]="${PERSONAL}"
    [personal/bin]="${PERSONAL}/bin"
    [personal/lib]="${PERSONAL}/lib"
    [personal/etc]="${PERSONAL}/etc"

    # home
    [src]="${SRC}"
    [git]="${GIT}"
    [pin]="${PIN}"
    [mine]="${GIT}/mine"
    [templates]="${TEMPLATES}"
    [Templates]="${TEMPLATES}"
    [desktop]="${DESKTOP}"
    [legacy]="${SRC}/legacy"
    [kernel]="${STUFF}/git/orgs/linux/linux"

    # git
    [doubleunix]="${GIT}/mine/doubleunix"
    [thedynamiclinker]="${GIT}/mine/thedynamiclinker"
    [hello-corporation]="${GIT}/mine/hello-corporation"
    [notarealdeveloper]="${GIT}/mine/notarealdeveloper"

    # stuff
    [stuff]="${STUFF}"
    [obsidian]="${OBSIDIAN}"
    [dropbox]="${DROPBOX}"
    [videos]="${STUFF}/videos"
    [pictures]="${STUFF}/pictures"
    [ih]="${IH}"

    # obsidian
    [a]="${OBSIDIAN}/A"
    [sudocode]="${OBSIDIAN}/Sudocode"
    [we-the-nameless]="${OBSIDIAN}/We The Nameless"
    [yhwh]="${OBSIDIAN}/YHWH"

    # code
    [code]="${CODE}"
    [linux]="${CODE}/linux"
    [python]="${CODE}/python"

    # code/lean
    [lean]="${CODE}/lean"
    [leancode]="${LEAN}/code"
    [lean4]="${LEAN}/lean4"
    [mathlib]="${LEAN}/mathlib4"

    # code/nix
    [hm]="$HOME/.config/home-manager"
    [home-manager]="$HOME/.config/home-manager"

    # documents
    [documents]="${DOCUMENTS:-$HOME/Documents}"
    [banks]="${DOCUMENTS:-$HOME/Documents}/banks"
    [car]="${DOCUMENTS:-$HOME/Documents}/car"
    [health]="${DOCUMENTS:-$HOME/Documents}/health"
    [landlording]="${DOCUMENTS:-$HOME/Documents}/landlording"
    [resources]="${DOCUMENTS:-$HOME/Documents}/resources"
    [resumes]="${DOCUMENTS:-$HOME/Documents}/resumes"
    [taxes]="${DOCUMENTS:-$HOME/Documents}/taxes"

    # ranger
    [ranger]="$HOME/.config/ranger"
)

for bashrc_key in src pin; do
    bashrc_dir=${dirs[$bashrc_key]}
    for bashrc_subdir in "$bashrc_dir"/*; do
        [[ -d $bashrc_subdir ]] || continue
        dirs[${bashrc_subdir##*/}]=$bashrc_subdir
    done
done
unset bashrc_key bashrc_dir bashrc_subdir

for bashrc_dir in "$PERSONAL/lib/bash" "$PERSONAL/bin"; do
    if [[ -d $bashrc_dir ]]; then
        remove_from_path "$bashrc_dir"
        PATH="$bashrc_dir${PATH:+:$PATH}"
    fi
done
for bashrc_dir in "$HOME/.local/bin" "$PERSONAL/bin/o" "$HOME/.ipython/profile_default/startup"; do
    if [[ -d $bashrc_dir ]]; then add_to_path "$bashrc_dir"; fi
done
if [[ -d $PERSONAL/lib/python ]]; then add_to_python_path "$PERSONAL/lib/python"; fi
unset bashrc_dir

export ERCHOMAI="${ERCHOMAI:-$SRC/bbl/formats/json}"

# personal/lib/bash/completions/alpha.sh

_alpha() {
    COMPREPLY=()
    command -v alpha >/dev/null 2>&1 || return 0
    local longopts=(  $(alpha --list longopts ) )
    local shortopts=( $(alpha --list shortopts) )
    local charsets=(  $(alpha --list charsets)  )
    local cur_word="${COMP_WORDS[COMP_CWORD]}"
    local prev_word="${COMP_WORDS[COMP_CWORD-1]}"

    # Complete to module names when the previous word is an option
    local listables=(charsets longopts shortopts)
    case $prev_word in
        -l|--list)  COMPREPLY=( $(compgen -W "${listables[*]}"  -- ${cur_word}) ); return;;
    esac

    # Completions for everything else
    case $cur_word in
        --*)        COMPREPLY=( $(compgen -W "${longopts[*]}"  -- ${cur_word}) ); return;;
        -*)         COMPREPLY=( $(compgen -W "${shortopts[*]}" -- ${cur_word}) ); return;;
        *)          COMPREPLY=( $(compgen -W "${charsets[*]}"  -- ${cur_word}) ); return;;
    esac
}

_bashrc_complete -F _alpha alpha

# personal/lib/bash/completions/crypt.sh

_crypt() {
    local opts=(open close create)
    local cur_word="${COMP_WORDS[COMP_CWORD]}"
    local prev_word="${COMP_WORDS[COMP_CWORD - 1]}"

    case "$prev_word" in
        open|close|create)
            mapfile -t COMPREPLY < <(compgen -f -- "$cur_word")
            return ;;
    esac

    COMPREPLY=( $(compgen -W "${opts[*]}" -- ${cur_word}) )
}
_bashrc_complete -o filenames -F _crypt crypt

# personal/lib/bash/completions/erchomai.sh

_erchomai_complete() {
    local cur prev file
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"

    # Pull Bible filenames from $ERCHOMAI
    local dir="${ERCHOMAI}"
    if [[ -z "$dir" ]]; then
        COMPREPLY=()
        return
    fi

    COMPREPLY=()
    [[ $prev != --list ]] || return 0
    for file in "$dir"/"$cur"*.json; do
        [[ -f $file ]] && COMPREPLY+=("${file##*/}")
    done
    return 0
}

_bashrc_complete -F _erchomai_complete ερχο
_bashrc_complete -F _erchomai_complete ερχομαι
_bashrc_complete -F _erchomai_complete erchomai
_bashrc_complete -F _erchomai_complete come

# personal/lib/bash/completions/goddammit.sh

# bash completion for my goddammit command

_goddammit() {
    COMPREPLY=()
    command -v goddammit >/dev/null 2>&1 || return 0
    local options=( $(goddammit --show) )
    local cur_word="${COMP_WORDS[COMP_CWORD]}"
    local prev_word="${COMP_WORDS[COMP_CWORD-1]}"
    case $cur_word in
        *) COMPREPLY=( $(compgen -W "${options[*]}"    -- ${cur_word}) );;
    esac
}

_bashrc_complete -F _goddammit goddammit

# Optional We The Nameless commands

export WE_THE_NAMELESS="${WE_THE_NAMELESS:-${dirs[we-the-nameless]}}"
if [[ -d $WE_THE_NAMELESS ]]; then
    for bashrc_dir in "$WE_THE_NAMELESS/bin" "$WE_THE_NAMELESS/bin2"; do
        if [[ -d $bashrc_dir ]]; then add_to_path "$bashrc_dir"; fi
    done
    unset bashrc_dir
    _wtn_build_complete() {
        local command=${COMP_WORDS[0]}
        local current trim kind reply i
        mapfile -t COMPREPLY < <("$command" --complete --bash "$COMP_LINE" "$COMP_POINT" \
            "${COMP_WORDS[@]:0:COMP_CWORD+1}")
        # Empty enum/free-form results must not fall back to unrelated filenames.
        compopt +o default +o dirnames +o filenames +o nospace 2>/dev/null || :
        case ${COMPREPLY[0]-} in
            @directories|@filenames)
                kind=-f
                [[ ${COMPREPLY[0]} == @directories ]] && kind=-d
                current=${COMPREPLY[1]}
                trim=${COMPREPLY[2]}
                mapfile -t COMPREPLY < <(compgen "$kind" -- "$current")
                compopt -o filenames 2>/dev/null || :
                for i in "${!COMPREPLY[@]}"; do
                    reply=${COMPREPLY[i]}
                    if [[ -d $reply ]]; then
                        # Readline cannot stat a path after its word-break prefix
                        # has been removed. Supply that directory slash ourselves.
                        if [[ ! -d ${reply:trim} ]]; then
                            reply=${reply%/}/
                        fi
                        if ((${#COMPREPLY[@]} == 1)); then
                            compopt -o nospace 2>/dev/null || :
                        fi
                    fi
                    COMPREPLY[i]=${reply:trim}
                done
                ;;
        esac
    }
    _bashrc_complete -F _wtn_build_complete build bin/build

    _egypt_complete() {
     local cur=${COMP_WORDS[COMP_CWORD]}
     if [[ $cur == -* ]]; then COMPREPLY=( $(compgen -W '--all --facts --format --category --codepoint --completion --help --update --version' -- "$cur") )
     else mapfile -t COMPREPLY < <(egypt --complete "$cur"); fi
    }
    _bashrc_complete -F _egypt_complete egypt
fi

# Personal aliases and optional tools

alias brcp='cd -- "$PERSONAL" && "$EDITOR" "$PERSONAL/etc/bashrc" && source "$HOME/.bashrc"'
alias crc='cd -- "$PERSONAL" && "$EDITOR" "$PERSONAL/etc/XCompose" && ibus restart'
alias ccrc='cat -- "$PERSONAL/etc/XCompose"'

# ranger
alias r='ranger'
alias rrc='cd -- "$PERSONAL" && $EDITOR etc/ranger/rc.conf'
alias rrcs='cd -- "$PERSONAL" && $EDITOR etc/ranger/scope.sh'

# cds
alias cs='c src'
alias cn='c nix'
alias cy='c yhwh'
alias cr='c root'
alias co='c obsidian'

# tex
alias lualatex='lualatex -interaction=nonstopmode'
set_up_pkg_config() {
    local out p sub name
    local deps=(zlib openssl bzip2 xz zstd libffi readline ncurses gdbm sqlite libuuid tk)
    for name in "${deps[@]}"; do
        if out="$(nix path-info --offline "nixpkgs#${name}.dev" 2>/dev/null)"; then
            for sub in lib/pkgconfig share/pkgconfig; do
                p="${out}/${sub}"
                [[ -d "$p" ]] && export PKG_CONFIG_PATH="$p${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
            done
        fi
    done
}

next() {
    local commit
    commit=$(git rev-list presentation...simple | tail -n 1)
    [[ -n $commit ]] || return 1
    git reset --hard "$commit"
}

sstc() {
    _bashrc_sudo systemctl status cachix-daemon@"${1:-${USER:-notarealdeveloper}}".service
}
ssrc() {
    _bashrc_sudo systemctl restart cachix-daemon@"${1:-${USER:-notarealdeveloper}}".service
}

# We're gonna need more aliases boys!
alias we='cd logos-demos/we-the-nameless'
alias m='make'
alias q='clear'
alias 🙏='codex'

n() {
  new 2 || return
  vim -c 'normal 4ggi' -c startinsert "$(
    find . -maxdepth 1 -type f -name 'TODO*' -printf '%T@ %p\n' |
      sort -nr |
      head -n 1 |
      cut -d' ' -f2-
  )"
}

export NIXPKGS_ALLOW_UNFREE=1

shorter_prompt

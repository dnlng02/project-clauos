function spin --description 'Install packages and log new installs you explicitly requested'
    if not set -q argv[1]
        echo 'Usage: spin package [package ...]' >&2
        return 2
    end

    for package in $argv
        if not string match -qr -- '^[a-zA-Z0-9_+@][a-zA-Z0-9_+@.-]*$' "$package"
            printf 'spin: expected an exact package name, got %s\n' "$package" >&2
            return 2
        end
    end

    # shortcut: snapshots assume no concurrent package changes; use transaction records if that becomes common.
    set -l before (command pacman -Qq)
    or return $status

    command sudo pacman -Syu -- $argv
    or return $status

    set -l after (command pacman -Qq)
    or begin
        echo 'spin: pacman succeeded, but the installed packages could not be checked for logging' >&2
        return 1
    end

    set -l added
    for package in $argv
        if not contains -- "$package" $before $added; and contains -- "$package" $after
            set -a added "$package"
        end
    end
    if not set -q added[1]
        return 0
    end

    # ~/.config/fish links into the repo, so resolving from this file finds the repo root.
    set -l log (path resolve (status dirname)/../../..)/installs.log
    set -l host (command uname -n)
    set -l timestamp (command date -Iseconds)

    # -f: the log is tracked, so a missing file means the repo was not found.
    test -f "$log"
    and printf '%s\n' "$timestamp  $host  "$added >> "$log"
    and return 0

    printf 'spin: packages were installed, but could not write the log at %s\n' "$log" >&2
    return 1
end

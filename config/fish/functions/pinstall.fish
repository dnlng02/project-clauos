function pinstall --description 'Install packages and log new installs you explicitly requested'
    if not set -q argv[1]
        echo 'Usage: pinstall package [package ...]' >&2
        return 2
    end

    for package in $argv
        if not string match -qr -- '^[a-zA-Z0-9_+@][a-zA-Z0-9_+@.-]*$' "$package"
            printf 'pinstall: expected an exact package name, got %s\n' "$package" >&2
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
        echo 'pinstall: pacman succeeded, but the installed packages could not be checked for logging' >&2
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

    set -l log "$HOME/pacman-installs.log"
    set -l header
    if not test -s "$log"
        set header \
            '# Personal package install history' \
            '# Records packages I explicitly named with pinstall that were newly installed.' \
            '# Excludes automatic dependencies, upgrades, reinstalls, and direct pacman commands.' \
            '# Format: timestamp  package'
    end

    set -l timestamp (command date -Iseconds)
    and printf '%s\n' $header "$timestamp  "$added >> "$log"
    and return 0

    printf 'pinstall: packages were installed, but could not write the log at %s\n' "$log" >&2
    return 1
end

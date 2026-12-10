#!/bin/sh

sinks=$(wpctl list audio sinks) || exit 1

# Sort by sink name so a reconnect doesn't reorder the cycle by runtime ID.
next=$(printf '%s\n' "$sinks" | LC_ALL=C sort -t "$(printf '\t')" -k2,2 | awk -F '\t' '
    NF >= 4 && $1 ~ /^[0-9]+$/ {
        ids[++count] = $1
        if ($4 == "*") current = count
    }
    END {
        if (count > 1) print ids[(current % count) + 1]
    }
')

[ -n "$next" ] || exit 0
wpctl set-default "$next"

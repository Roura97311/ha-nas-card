#!/bin/sh
# Optional DSM helper for checking package IDs locally. No network or changes.
# Read metadata as text. Never execute package-provided INFO files.
set -eu
printf 'package\tdisplayname\tversion\tmaintainer\n'
for info in /var/packages/*/INFO; do
    [ -r "$info" ] || continue
    awk '
        /^(package|displayname|version|maintainer)=/ {
            pos = index($0, "=")
            key = substr($0, 1, pos - 1)
            value = substr($0, pos + 1)
            gsub(/^"|"$/, "", value)
            gsub(/[[:cntrl:]]/, " ", value)
            fields[key] = value
        }
        END {
            if (fields["package"] != "")
                printf "%s\t%s\t%s\t%s\n", fields["package"], fields["displayname"], fields["version"], fields["maintainer"]
        }
    ' "$info"
done

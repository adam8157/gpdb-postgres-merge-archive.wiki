#!/bin/bash
cd ~/workspace/gpdb-postgres-merge
pattern="$1"
shift
files=( "$@" )
if [ -z "$pattern" ] ; then
    echo "Usage: $0 PATTERN [FILE [...]]"
    exit 1
fi
tips=(
    postgres/REL9_6_STABLE
    postgres/REL9_5_STABLE
    postgres/REL9_4_STABLE
    postgres/REL9_3_STABLE
    postgres/REL9_2_STABLE
    postgres/REL9_1_STABLE
    postgres/REL9_0_STABLE
    gpdb/master
    rel/iter3.1
    iteration_3_redux
    postgres/REL8_2_STABLE
    postgres/REL8_3_STABLE
    postgres/REL8_4_STABLE
)
for branch in "${tips[@]}"; do
    echo -e "\n++++++++++++++++++++++++\n$branch\n++++++++++++++++++++++++\n"
    if [ -z "$files" ] ; then
        git grep -F --color=always "$pattern" "$branch"
    else
        for path in "${files[@]}"; do
            echo "$branch:$path"
            git show "$branch:$path" | grep --fixed-strings -C3 --color=always "$pattern" # | sed 's/    /\\t/g'
        done
    fi
done

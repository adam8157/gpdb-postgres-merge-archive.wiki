# tip-grep

[[Get it here|tip-grep]]

Does a `git grep` for a text snippet on the head (tip) of each "interesting"
branch. For us, the interesting branches are postgres stable branches, gpdb
master, and our own branches pointing at iteration ends. Adding or removing a
branch should be pretty obvious, just edit the script, it's short.

Usage:

    tip-grep PATTERN [FILE [...]]

PATTERN is the text to search for, currently interpreted as a fixed string (not
a regexp). To make it be interpreted as a regexp, edit the script by removing
the '--fixed-strings' from the git grep command.

Examples:

    # Search across branches for text in a file
    tip-grep tip-grep IndexScan_BeginIndexScan src/backend/executor/execDynamicIndexScan.c

    # Search across branches for text in any file in the current working directory
    tip-grep tip-grep IndexScan_BeginIndexScan
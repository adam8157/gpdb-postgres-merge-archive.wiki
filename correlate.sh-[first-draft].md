This is a set of three scripts that work together in an attempt to tell you *where* both sides of a merge conflict come from -- specifically, if either side (or both) comes from an upstream version of Postgres. It's very sloppy and uses a weak heuristic (the size of the diff), and there are very few comments at the moment (sorry), but hopefully it can paint a picture of where a file comes from.

The top-level script is `correlate.sh`. Put it in the top level of your local git clone of gpdb, and add postgres as a git remote. Save the other two scripts in the same directory and make them executable (you don't have to call them directly). Point `correlate.sh` at a file with merge conflicts and it will try to tell you, for each conflict, whether either side came from upstream Postgres (and which versions).

Eventually I should rewrite this into a single utility, with comments. Preferably with something that's not Awk or Perl.

### `correlate.sh`
```
#! /bin/bash
#
# Usage: ./correlate.sh SOURCE_FILE
#
# Attempts to figure out which of the upstream BRANCHES (hard-coded below in the
# script) the different sides of a merge conflict come from.
#
# DON'T RELY ON THIS FOR HARD FACTS. The heuristics are poor when applied to a
# specific conflict and branch, but applied over an entire file and all the
# BRANCHES, it may be able to paint a better picture of where pieces of a file
# have come from.
#
# You need the annotate-diffs.awk and resolve-merge-hunk.pl scripts for this to
# work. Make them executable (or modify this script so they don't need to be).
#
# Known Bugs: if either side of the merge conflict removes all the code that is
# conflicting, that side will be correlated with *all* branches.
#

set -o pipefail
set -o errexit
set -o nounset

BRANCHES="
	postgres/REL8_2_STABLE
	postgres/REL8_3_STABLE
	postgres/REL8_4_STABLE
	postgres/REL9_0_STABLE
	postgres/REL9_1_STABLE
	postgres/REL9_2_STABLE
	postgres/REL9_3_STABLE
	postgres/REL9_4_STABLE
	postgres/REL9_5_STABLE
	postgres/REL9_6_STABLE
"

file=${1}
tmpfile=$(mktemp)

if [ ! -f "$file" ]; then
	>&2 echo "file '$file' does not exist"
	exit 1
fi

cp "$file" "$tmpfile"
trap "mv '$tmpfile' '$file'" EXIT

num_conflicts=$(./resolve-merge-hunk.pl --count "$tmpfile")

function print_stats()
{
	tmpfile=$1
	strategy=$2
	index=$3
	file=$4

	./resolve-merge-hunk.pl "$tmpfile" "$strategy" "$index" > "$file"
	for branch in $BRANCHES; do
		echo -n "$index:$branch:$strategy:"
		git diff --patience --numstat "$branch" "$file" | awk '{print $1 + $2}'
	done
}

for ((i = 0; i < ${num_conflicts}; ++i)); do
	(
		print_stats "$tmpfile" 'none'   "$i" "$file";
		print_stats "$tmpfile" 'ours'   "$i" "$file";
		print_stats "$tmpfile" 'theirs' "$i" "$file";
	) | tee /tmp/out.$i | sort
done | ./annotate-diffs.awk
```
### `resolve-merge-hunk.pl`
```
#!/usr/bin/perl
#
# Choose one side or another of (or entirely delete) a single merge conflict.
# Output the resulting file to stdout. Passing --count will simply count the
# number of conflicts available.
#
# WARNING: messy and draft-state. Very little error-checking is done! This is
# based on the resolve-whitespace-diffs.pl script used in the merge.
#
# Usage:
#
# ./resolve-merge-hunk.pl FILE [ ours | theirs | none ] CONFLICT_INDEX
#
#    where CONFLICT_INDEX is zero-based, not one-based.
#
# Example:
#
# ./resolve-merge-hunk.pl --count src/myfile.c    # e.g. outputs 12
# ./resolve-merge-hunk.pl src/myfile.c theirs 0   # replaces the first conflict with the incoming version
# ./resolve-merge-hunk.pl src/myfile.c ours 11    # replaces the last conflict with the HEAD version
# ./resolve-merge-hunk.pl src/myfile.c none 1     # deletes all of the second conflict
#

use strict;
use warnings;

use File::Copy;

my $glob_outfh;

# Count the number of merge conflict markers in a file.
sub count_markers
{
    my ($infile) = @_;
	my $count = 0;

    # Open input file
    open(my $infh, '<', $infile) or die "Could not open file '$infile' $!";

    while (my $line = <$infh>) {
        if ($line eq "<<<<<<< HEAD\n")
		{
			$count += 1;
		}
	}

	return $count;
}

# Resolve hunks in given file. The result is output to stdout.
sub process_file
{
    my ($infile, $resolve_state, $hunk_index) = @_;

    # Open input file
    open(my $infh, '<', $infile) or die "Could not open file '$infile' $!";

    $glob_outfh = *STDOUT;

    # Process the file.
    my $state = 'normal';

    my $head = '';
    my $upstream = '';
    my $hunk = '';

	my $current_index = 0;

    while (my $line = <$infh>) {
        # Look for diff hunk markers, and enter the desired state.
        if ($line eq "<<<<<<< HEAD\n")
        {
            $state = 'head';
            $hunk .= $line;
            next;
        }
        if ($line eq "=======\n")
        {
            $state = 'upstream';
            $hunk .= $line;
            next;
        }
        if ($line =~ /^>>>>>>> .*\n/)
        {
            $hunk .= $line;

            # $hunk now contains the whole hunk, with diff markers and all.
            if ($current_index eq $hunk_index)
            {
                # This is the right hunk; resolve it per the user's directions.
                if ($resolve_state eq 'ours')
                {
                    print $glob_outfh "$head";
                }
                elsif ($resolve_state eq 'theirs')
                {
                    print $glob_outfh "$upstream";
                }
				elsif ($resolve_state eq 'none')
				{
					# Print nothing; remove the hunk entirely.
				}
				else
				{
					die "resolve state of '$resolve_state' is invalid"
				}
            }
            else
            {
                # This isn't the right hunk; print it as-is.
                print $glob_outfh "$hunk";
            }

			$current_index += 1;

            # Reset the hunk variables, and state.
            $head = '';
            $upstream = '';
            $hunk = '';

            $state = 'normal';
            next;
        }

        # Not a marker.
        if ($state eq 'head')
        {
            $head .= $line;
            $hunk .= $line;
        }
        if ($state eq 'upstream')
        {
            $upstream .= $line;
            $hunk .= $line;
        }
        if ($state eq 'normal')
        {
            print $glob_outfh "$line";
        }
    }

    close $infh;
}

if ("$ARGV[0]" eq '--count')
{
	my $count = count_markers($ARGV[1]);
	print "$count\n";
}
else
{
	process_file($ARGV[0], $ARGV[1], $ARGV[2]);
}
```
### `annotate-diffs.awk`
```
#! /usr/bin/awk -f 
#
# Tightly coupled to ./correlate.sh. Takes the raw output from that script and
# turns it into guesses of which sides of merge conflicts come from which
# branches.
#
# Very hacky. Rewrite in something saner.
#

function output_branch() {
	if (ourCost <= noneCost) {
		ours = "HEAD";
	} else {
		ours = "";
	}

	if (theirCost <= noneCost) {
		theirs = "UPSTREAM";
	} else {
		theirs = "";
	}
	print curBranch, noneCost, ourCost, theirCost, "\t", ours, "\t", theirs;
}

BEGIN {
	FS=":";
	curIndex = -1;
	curBranch = "";
}
curBranch != $2 {
	if (curBranch == "") {
		curBranch=$2;
	} else {
		output_branch();
		curBranch=$2;
	}
}
curIndex != $1 {
	curIndex=$1;
	print curIndex;
}
$3 == "none"   { noneCost = $4; }
$3 == "ours"   { ourCost = $4; }
$3 == "theirs" { theirCost = $4; }
END {
	output_branch();
}
```
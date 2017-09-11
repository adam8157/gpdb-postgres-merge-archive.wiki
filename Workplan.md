# PostgreSQL 8.4 Merge Toe-stepping avoidance

Fixing the conflicts during the merge in a distributed fashion runs the risk
of multiple people working on the same thing. To avoid stepping on each others
toes, when starting to resolve conflicts in a directory, put your name on the
entry in the table below.

The lists below are a rough initial cut of the file structure, each entry can
be split if it seems too much to tackle. Simply add the subdirectories, or
file patterns to the list, put your name down on where you're working and leave
the other ones blank.

Greenplum specific directories are omitted from this list since they by nature
won't have merge conflicts.

## Backend

Path                        | Hacker(s)
----------------------------|---------------------
`src/backend/access/aocs` |
`src/backend/access/appendonly` |
`src/backend/access/bitmap` |
`src/backend/access/common` |
`src/backend/access/external` |
`src/backend/access/gin` |
`src/backend/access/gist` |
`src/backend/access/hash` |
`src/backend/access/heap` |
`src/backend/access/index` |
`src/backend/access/nbtree` |
`src/backend/access/transam` |
`src/backend/bootstrap`     | 
`src/backend/catalog`       |
`src/backend/cdb`           |
`src/backend/codegen`       |
`src/backend/commands`      |
`src/backend/executor/node*`      |
`src/backend/executor/exec*`      |
`src/backend/executor/<remaining>`      |
`src/backend/fts`           |
`src/backend/gp_libpq_fe`   |
`src/backend/gpopt`         |
`src/backend/lib`           |
`src/backend/libpq`         |
`src/backend/main`          |
`src/backend/nodes`         |
`src/backend/optimizer/path`     |
`src/backend/optimizer/plan`     |
`src/backend/optimizer/prep`     |
`src/backend/optimizer/util`     |
`src/backend/parser`        |
`src/backend/po`            |
`src/backend/port`          |
`src/backend/postmaster`    | @jchampio
`src/backend/regex`         |
`src/backend/replication`   |
`src/backend/rewrite`       |
`src/backend/snowball`      |
`src/backend/storage`       |
`src/backend/tcop`          |
`src/backend/tsearch`       |
`src/backend/utils`         | @tmeyer
`src/backend/utils/adt`         |
`src/backend/utils/<remaining>` |

## Frontend

Path                        | Hacker(s)
----------------------------|---------------------
`src/interfaces/`           | 

## Utils

Path                        | Hacker(s)
----------------------------|---------------------
`src/bin/pg_dump`           | @tmeyer
`src/bin/pg_ctl`           | @tmeyer
`src/bin/psql`           |
`src/bin/initdb`           | @jchampio
`src/bin/<remaining>`           |

## Languages

Path                        | Hacker(s)
----------------------------|---------------------
`src/pl/plpgsql`            |
`src/pl/plperl`            |
`src/pl/plpython`            |
`src/pl/pltcl`            |

## The rest..

Path                        | Hacker(s)
----------------------------|---------------------
`configure.in` | @jchampio
`contrib` |
`src/makefiles` |
`src/port` | 
`src/template` |
`src/test` |
`src/timezone` |
`src/tools` |
`src/tutorial` |

## Notes

### Header files

`src/include` has been omitted from this list since the risk for toestepping
is high there. Rather than fixing it in isolation, diffs in there should be
fixed as the corresponding `.c` file is handled.

### Greenplum files

Files under Greenplum specific directories such as `src/backend/cdb/` and
`src/backend/utils/datumstream` etc are not going to conflict, since they
don't exist upstream, but might still need conflict resolution. Any API
changes in the merge might affect code here, so when merging changes do a
`git grep` to see if there are callsites that needs to be updated.

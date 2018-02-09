I scanned through the commit log, and picked all the commits that seemed "interesting". These possibly need to be mentioned in the merge commit message, or extracted into separate PRs against master, or something else.

# Things to mention in the commit message

* Whitespace is significant in tests
* psql line endings
* default bytea_output changed to 'hex'

# Commit message draft

Cherry picked bug fixes:

This includes cherry-picks of some upstream commits from later in the 9.0 series,
or from later PostgreSQL versions, to fix bugs that the regression tests happened
to hit.

* Update PL/perl tests for multi-dimensional arrays, to match PostgreSQL v10.
  We had backported the feature earlier, so let's keep the tests in sync. Also
  update one related error message to match upstream.

* To fix join removal bugs, all of src/backend/optimizer/plan/analyzejoins.c was
  cherry-picked from the tip of Postgres REL9_0_STABLE branch. Also, commits
  b78f6264eb and bab9f1d585b.

* Commit c45841f9e1, to fix a bug with whole-row references to append subplans.

* Commit 894fc6b763, to fix a bug in aclexplode function.

* Commit ea46000a40, to "Arrange for client authentication to occur before we
  select a specific database to connect to". We had backported this earlier
  already, this brings in more parts that are now applicable to GPDB. This
  allows us to remove some hacks in place that worked around the lack of
  BKI_ROWTYPE_OID, which we now have.

* Commit b220b5a3e3, to avoid crashing when we have problems unlinking files
  post-commit.


# Remaining interesting commits not covered by the above.


```
commit 1e829326fcfd28ebae7b4920c860bcdfde93237d
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Wed Feb 7 23:38:09 2018 +0200

    Fix 'storage' test failure.
    
    The proximate cause was that now that the flat files are gone, the XID
    warn and stop limits, in shared memory, are only updated when VACUUM runs.
    Previously, they were updated whenever the flat file was rebuilt, which
    included VACUUM, but also at database startup, and at CREATE DATABASE.
    
    The test assumed that the limits in shared memory were set when the test
    starts, which would not necessarily be true for a freshly started up
    cluster. Also, after running CREATE DATABASE, it assumed that you would
    immediately start to see wraparound warnings, if the new database's
    datfrozenxid was old, but now that only starts to happen after the next
    VACUUM updates the shared memory variables.
    
    Also, the error messages had changed in the upstream. I restored the
    hint on reaching the stop limit, to suggest lowerign xid_stop_limit GUC
    again. Since it was a delibarate change in GPDB, to have that hint, let's
    keep it. (Whether that suggestion with xid_stop_limit is a good idea or
    not is a different story.)
    
    There are a lot of questionable things here. Like never vacuuming
    template0, and allowing its datfrozenxid to wrap around in the first place.
    But I'm not going to start fixing that as part of the merge. These changes
    make the regression test pass again.

commit 586984d5bf25deaf0ab672f77b6b37ca9e12cfdf
Author: Daniel Gustafsson <dgustafsson@pivotal.io>
Date:   Wed Feb 7 21:36:37 2018 +0100

    Fix TableAttrs query in pg_dump
    
    The attencoding is no more, so we need to guard against the fnumber
    being negative to avoid error messages.

commit a4ab18e8fc794a45679192cd6c724b64c835c694
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Wed Feb 7 19:06:52 2018 +0200

    Silence failure with ORCA. Add a FIXME.
    
    This is a bug we need to fix. But it seems like a pre-existing issue, it
    was only revealed now because we added btree and hash operator classes to
    hstore, and tests to exercise them. I bet you could reproduce the error
    with any other user-defined datatype with btree and hash opclasses.

commit efac1c1fffec00454e487843db9d599e8ba05745
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Wed Feb 7 14:01:02 2018 +0200

    We no longer allow two function parameters to have the same name.
    
    Fix test to not do that.

commit df626f5ced2d093852bc4263ec56db7444553f27
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Wed Feb 7 12:10:50 2018 +0200

    Update tests on multi-dimensional arrays to match PostgreSQL v10.
    
    We had back-ported these changes earlier. Let's keep the regression tests
    in sync.
    
    Also update one error message on multi-dimensional arrays to match upstream.

commit 6ddca048ac66dc0640000041641291270478867e
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Wed Feb 7 09:26:06 2018 +0200

    Make gpdiff a bit smarter about EXPLAIN (COSTS OFF).
    
    * Don't apply the usual EXPLAIN re-formatting to EXPLAIN (COSTS OFF). Most
      of the EXPLAIN (COSTS OFF) statements in the regression suite had the
      "EXPLAIN (COSTS OFF)" on a separate line, and gpdiff actually didn't
      recognize those as EXPLAIN statements at all. That was good, but let's
      make this more robust, and also make it work as we'd like when the
      statement is on the same line as the EXPLAIN.
    
    * Don't re-order rows in EXPLAIN output. The order of EXPLAIN is
      well-defined, and if e.g. the inner and outer sides of a join are swapped,
      we want to know.

commit b7def9fdf1e4b37c1f70dd734804b3b0ac91702d
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Tue Feb 6 22:02:14 2018 +0200

    Fix deferred constraints.
    
    Allow internal triggers created for deferred unique constraints to fire on
    segments. Foreign keys are still disabled.

commit d87f38139949d7b27f91f1184d79e28252087612
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Tue Feb 6 19:34:28 2018 +0200

    Use VERBOSE option, memory usage details are now not printed otherwise.

commit 6a494ac2168a2165d467b31341de0dd61b94c751
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Mon Feb 5 16:07:34 2018 +0200

    Cherry-pick join removal bug fixes.
    
    I took the contents of analyzejoins.c from the tip of REL9_0_STABLE of
    analyzejoins.c, and cherry-picked commit the rest of changes from upstream
    commit bab9f1d585b.
    
    This was needed to fix a few failures where the planner failed to find any
    legal joins. This showed up as  errors like this in the 'information_schema'
    test:
    
    ERROR:  Query requires a feature that has been disabled by a configuration setting.
    DETAIL:  Could not devise a query plan for the given query.
    
    There are more errors with that message in other tests that this doesn't
    seem to fix yet, though. I'll keep investigating those, but this is clearly
    a step in the right direction.

commit c6440a96d7325ae9ba0965a682036efb6a832885
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Mon Feb 5 11:39:13 2018 +0200

    Cherry-pick "Rework join-removal logic as per recent discussion."
    
    This fixes the 'gp_toolkit' failure. In those queries, a LEFT JOIN was
    incorrectly being removed.
    
    commit b78f6264eba33e2966447572b8261e353df01e59
    Author: Tom Lane <tgl@sss.pgh.pa.us>
    Date:   Sun Mar 28 22:59:34 2010 +0000
    
        Rework join-removal logic as per recent discussion.  In particular this
        fixes things so that it works for cases where nested removals are possible.
        The overhead of the optimization should be significantly less, as well.

commit 56edb09c6580256203935d5167110fcca841c14f
Author: Daniel Gustafsson <dgustafsson@pivotal.io>
Date:   Fri Feb 2 21:28:35 2018 +0100

    Another attempt at fixing auth_constraints
    
    Since we no longer can trigger on DML against the system catalog,
    add the superuser check WARNING that was lost from the trigger to
    check_auth_time_constraints().
    
    In order for a time constraint to be placed on a superuser, another
    superuser must override the system catalog DML protection and
    insert it directly into the catalog bypassing the normal ALTER ROLE
    syntax. The warning the trigger gave won't deter an admin that will
    go to such lengths, so for now lets keep it simple and add a check
    such that it can easily be picked up at least.

commit 8ec14a8c184f72bf213952a668961cc551076b35
Author: Daniel Gustafsson <dgustafsson@pivotal.io>
Date:   Thu Feb 1 17:02:53 2018 +0100

    Update mock files to match new explain code

commit ae5cd738d2bb9f62aaf2e328091bd2da3767a8f4
Author: Daniel Gustafsson <dgustafsson@pivotal.io>
Date:   Wed Jan 31 22:54:52 2018 +0100

    Move Greenplum specific code to explain_gp.c

commit 1a2158bdda9b810df9c903e4b14ede25637ef9e7
Author: Daniel Gustafsson <dgustafsson@pivotal.io>
Date:   Wed Jan 31 12:35:13 2018 +0100

    Use upstream row counts and sort key printing
    
    Revert to using the upstream way of printing row counts to make
    the plans less vertically noisy. Also refactor the sort key
    printing to closer match what is in upstream. The underlying
    data is rather different so show_sort_info() is completely
    different, but at least keeping the API intact will highlight
    merge conflicts when we need to update our code.

commit 294a4b1813caf77b2cba9a78157f1298a3628514
Author: Daniel Gustafsson <dgustafsson@pivotal.io>
Date:   Wed Jan 31 10:48:04 2018 +0100

    Include cdbexplain.c in explain.c
    
    Since the functions in cdbexplan.c will need to use the new static
    API in explain.c, rather than exposing that let's just #include
    the file as it's only used from explain.c. The alternative would
    be to concatenate the contents into explain.c but that wouldn't
    improve mergeability and readability (since the result would be
    huge) so let's take this opportunity to move GPDB specific code
    out from explain.c instead.
    
    This is not the end result as the file should be moved as well
    to src/backends/commands, but that will be a later follow-up
    commit.

commit 865207722dfdd41055bef39502cf0b5ae5647973
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Tue Jan 30 11:26:08 2018 +0200

    Remove the custom_variable_classes parameter.
    
    Validating the custom variable classes was causing grief in with the new
    plpgsql.variable_conflict GUC. If you set that GUC after loading plpgsql
    in the QD, plpgsql migh still not be loaded in QE processes. If the GUC
    was changed in the QD, the QD would dispatch the new value to QE processes,
    which threw an error because the 'plpgsql' custom variable class was not
    defined.
    
    To fix,  cherry-pick upstream commit from 9.2, to remove the GUC and the
    validation of custom variable classes altogether.
    
    Upstream commit:
    
    commit 1a00c0ef5368bb7b8ddcb3cf279df36577918ac4
    Author: Tom Lane <tgl@sss.pgh.pa.us>
    Date:   Tue Oct 4 12:36:18 2011 -0400
    
        Remove the custom_variable_classes parameter.
    
        This variable provides only marginal error-prevention capability (since
        it can only check the prefix of a qualified GUC name), and the consensus
        is that that isn't worth the amount of hassle that maintaining the setting
        creates for DBAs.  So, let's just remove it.
    
        With this commit, the system will silently accept a value for any qualified
        GUC name at all, whether it has anything to do with any known extension or
        not.  (Unqualified names still have to match known built-in settings,
        though; and you will get a WARNING at extension load time if there's an
        unrecognized setting with that extension's prefix.)
    
        There's still some discussion ongoing about whether to tighten that up and
        if so how; but if we do come up with a solution, it's not likely to look
        anything like custom_variable_classes.

commit 099ac12f7f98d4ce6290e384f2f20485dac027bb
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Tue Jan 30 10:09:35 2018 +0200

    Cherry-pick upstream fix for bug triggered by 'qp_union_intesect' test.
    
    Failure:
    
    UPDATE dml_union_r SET d = 20000 WHERE a in (SELECT a FROM dml_union_r UNION ALL SELECT a FROM dml_union_s);
    ERROR:  Unexpected internal error (tupleremap.c:500)
    DETAIL:  FailedAssertion("!(typmod >= 0)", File: "tupleremap.c", Line: 500)
    
    Upstream commit:
    
I HAD THIS WRONG IN THE COMMIT MESSAGE. CORRECT UPSTREAM COMMIT c45841f9e199a05c95cb8af51ebc97470fec17b8:

commit c45841f9e199a05c95cb8af51ebc97470fec17b8
Author: Tom Lane <tgl@sss.pgh.pa.us>
Date:   Fri Jul 11 19:12:48 2014 -0400

    Fix bug with whole-row references to append subplans.
    
    ExecEvalWholeRowVar incorrectly supposed that it could "bless" the source
    TupleTableSlot just once per query.  But if the input is coming from an
    Append (or, perhaps, other cases?) more than one slot might be returned
    over the query run.  This led to "record type has not been registered"
    errors when a composite datum was extracted from a non-blessed slot.
    
    This bug has been there a long time; I guess it escaped notice because when
    dealing with subqueries the planner tends to expand whole-row Vars into
    RowExprs, which don't have the same problem.  It is possible to trigger
    the problem in all active branches, though, as illustrated by the added
    regression test.


commit c5b0be13dca68dd230a76e9e7f8a71ffadcc47a8
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Mon Jan 29 11:49:43 2018 +0200

    Fix 'foreign_data' test, by cherry-picking a later commit.
    
    The aclexplode function was changed later in the 9.0 release cycle. I'm not
    sure why we seem to require that fix, in order to pass the foreign_data
    tests, while in the upstream that particular test passed even without it.
    But since this fixes it, that's good enough for me.
    
    Upstream commit:
    
    commit 894fc6b763c2053c01a5be5d20a76d1db650547d
    Author: Tom Lane <tgl@sss.pgh.pa.us>
    Date:   Tue Jan 12 02:39:22 2010 +0000
    
        Fix aclexplode to not explode on a zero-entry ACL array.
        (An Assert is no substitute for thinking clearly :-()
    
        Minor style kibitzing too.
    
        Per report from Robert Treat.

commit 23707efa6bc3994a300113f7d069d74625b377ed
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Fri Jan 26 19:47:01 2018 +0200

    If we remove a trivial SubQueryScan, keep its Flow.
    
    NOTE: I think we should do this in 5X_STABLE and master too! This showed
    up in the regression tests as an assertion failure on this query:
    
    INSERT INTO pg_attribute SELECT distinct on(attrelid, attnum) * FROM gp_dist_random('pg_attribute') WHERE attname='a' AND attrelid='oldcor'::regclass;
    FATAL:  Unexpected internal error (nodeMotion.c:251)
    DETAIL:  FailedAssertion("!(!"Non-active motion is executed")", File: "nodeMotion.c", Line: 251)
    
    The reason it failed is that the ModifyTable node at the top, on a
    master-only table, was attempted to be execued on segments. This used to not
    fail, even though we removed the SubqueryScan, because on an INSERT, we set
    the Flow of the top node later in the planning, in apply_motion(). But in
    principle, I think you could write a query that doesn't even use
    INSERT/UPDATE/DELETE, such that removing a trivial SubqueryScan also removes
    a Flow that was important.

commit c69e0ce9fe97c0bed5a786e52222057be5792657
Author: Jacob Champion <pchampion@pivotal.io>
Date:   Thu Jan 25 14:00:15 2018 -0800

    auth.c: reimplement check_auth_time_constraints_internal
    
    Now that flat files are gone, we need to walk pg_auth_time_constraint
    directly when checking time-based authorization.
    
    For this to work during client authentication, we need the same
    modifications for pg_auth_time_constraint that have already been applied
    to pg_authid and pg_auth_members:
    
    - we need an index and row schema for the relation
    - the relation and its index must be marked critical/shared and be
      explicitly loaded during relcache initialization
    - when walking the relation, if relcache initialization isn't done yet,
      we can't use the index

commit b134f2de606744b749853cf063058c06c5381c08
Author: Jacob Champion <pchampion@pivotal.io>
Date:   Thu Jan 25 10:27:51 2018 -0800

    catalog: backport client authn fixes, remove hacks
    
    Partially backport pieces of the following commit from upstream, which
    has already had a significant portion applied:
    
    commit ea46000a40cf583401504e095ca1a49f57fa0227
    Author: Tom Lane <tgl@sss.pgh.pa.us>
    Date:   Tue Apr 20 23:48:47 2010 +0000
    
            Arrange for client authentication to occur before we select a specific
            database to connect to. This is necessary for the walsender code to work
            properly (it was previously using an untenable assumption that template1 would
            always be available to connect to).  This also gets rid of a small security
            shortcoming that was introduced in the original patch to eliminate the flat
            authentication files: before, you could find out whether or not the requested
            database existed even if you couldn't pass the authentication checks.
    
            The changes needed to support this are mainly just to treat pg_authid and
            pg_auth_members as nailed relations, so that we can read them without having
            to be able to locate real pg_class entries for them.  This mechanism was
            already debugged for pg_database, but we hadn't recognized the value of
            applying it to those catalogs too.
    
            Since the current code doesn't have support for accessing toast tables before
            we've brought up all of the relcache, remove pg_authid's toast table to ensure
            that no one can store an out-of-line toasted value of rolpassword.  The case
            seems quite unlikely to occur in practice, and was effectively unsupported
            anyway in the old "flatfiles" implementation.
    
            Update genbki.pl to actually implement the same rules as bootstrap.c does for
            not-nullability of catalog columns.  The previous coding was a bit cheesy but
            worked all right for the previous set of bootstrap catalogs.  It does not work
            for pg_authid, where rolvaliduntil needs to be nullable.
    
            Initdb forced due to minor catalog changes (mainly the toast table removal).
    
    This allows us to remove some hacks in place that worked around the lack
    of BKI_ROWTYPE_OID, which we now have.

commit e94a84dc63d559c15ff4bf87996d279760e0d60c
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Thu Jan 25 13:45:07 2018 +0200

    Change the default line-ending format in psql.
    
    Commit 1753337cf5 introduced the new format, and also changed the default.
    We had backported the introduction of the new format in GDPB, along with
    the rest of 'psql', but we had changed the default back to the old format.
    Now that we reached that commit in the merge, let's get on with times and
    change the default to match upstream.

commit 9cdd0f54ab625b19814ccdbb844d59eebe0a7dac
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Wed Jan 24 23:55:56 2018 +0200

    Fix FOR SHARE / FOR UPDATE, at least in simple cases.
    
    There are two lines of attack in the same commit:
    
    1. Fix handling of the new LockRows plan type. Add walker/mutator,
       serialization, etc.
    
    2. Don't create a LockRows node for distributed tables. In GPDB, any
       updates on a distributed table grabs an ExclusiveLock, which locks out
       all other processes. Therefore, you don't need tuple-level locks. (We
       didn't acquire them before this merge either.)
    
    FIXME:
    
    There are still this issue, if you have distributed plan, with LockRows
    nodes:
    
    postgres=# create table foo (id int4) distributed by (id);
    CREATE TABLE
    postgres=# select * from foo, pg_class for update;
    ERROR:  no parameter found for initplan subquery (cdbsubplan.c:285)

commit b220b5a3e375243b1276776ead649bad0b87a53a
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Wed Jan 24 12:42:01 2018 +0200

    Cherry-pick "Avoid crashing when we have problems unlinking files post-commit."
    
    We had already picked parts of that, more or less by accident, as part of
    the merge or the walreplication work. The situation now was that places
    had the smgrexists() guards before smgrunlink() calls, but others did not.
    mdunlink() was still the old version that required the guards, so those
    calls where the smgrexists() guards had already been removed, you now got
    warnings about missing FSM and VM files. To fix, cherry-pick the rest of
    the upstream commit that removed the smgrexists() calls and made mdunlink()
    not complain if extra forks are not found.
    
    This is a cherry-pick of this upstream commit, from PostgreSQL 9.0.7:
    
    commit 61dd2ffaff1be5768151e72aca030d7755255b26
    Author: Tom Lane <tgl@sss.pgh.pa.us>
    Date:   Tue Dec 20 15:00:47 2011 -0500
    
        Avoid crashing when we have problems unlinking files post-commit.
    
        smgrdounlink takes care to not throw an ERROR if it fails to unlink
        something, but that caution was rendered useless by commit
        3396000684b41e7e9467d1abc67152b39e697035, which put an smgrexists call in
        front of it; smgrexists *does* throw error if anything looks funny, such
        as getting a permissions error from trying to open the file.  If that
        happens post-commit, you get a PANIC, and what's worse the same logic
        appears in the WAL replay code, so the database even fails to restart.
    
        Restore the intended behavior by removing the smgrexists call --- it isn't
        accomplishing anything that we can't do better by adjusting mdunlink's
        ideas of whether it ought to warn about ENOENT or not.
    
        Per report from Joseph Shraibman of unrecoverable crash after trying to
        drop a table whose FSM fork had somehow gotten chmod'd to 000 permissions.
        Backpatch to 8.4, where the bogus coding was introduced.

commit 1978c02614ec43e2b0a9601312464ce07d749f73
Author: Jacob Champion <pchampion@pivotal.io>
Date:   Tue Jan 23 18:29:57 2018 -0800

    ExecInitDML: initialize estate->es_result_relation_info
    
    ...just like ModifyTable does. We rely on it in our code path as well.

commit 183a1d7f5766b9bc6f46c906e0691db6244beb7a
Author: Heikki Linnakangas <hlinnakangas@pivotal.io>
Date:   Tue Jan 23 14:53:44 2018 +0200

    Renumber some OIDs, to match upstream and avoid duplicates.

```

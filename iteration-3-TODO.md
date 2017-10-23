This is a list of blockers before we can merge `iteration_3_redux` branch into `master`:

* PR [#3549](https://github.com/greenplum-db/gpdb/pull/3539), to be reviewed and committed to `master`

* PR [#3610] (https://github.com/greenplum-db/gpdb/pull/3610) to remove unstable test, to be reviewed and committed to 'master'.

* Failure in gpperfmon tests. `skew_cpu` isn't calculated correctly for some reason. See e.g. https://gpdb.data.pivotal.ci/teams/main/pipelines/postgres_merge/jobs/MM_gpperfmon/builds/12. Jacob opened a github issue about his theory on why it's failing: https://github.com/greenplum-db/gpdb/issues/3585

* (DONE, waiting for the pipeline to confirm that it's fixed) ExecInsert scribbles on existing tuples. This is causing the `MM_gpcheckcat` failure. Jacob has a WIP patch for that: https://github.com/jchampio/gpdb/commit/a28f67e2ff730d3bc727d77863f92d6112dafba3


So everything compiles and you are able to bring up a cluster. Now we need to resolve test failures.

# Unit Tests
We have unit tests for our `src/backend/` C code and for our Python utility libraries.
## CMockery
We use the CMockery unit test framework to test some of our `src/backend/` C code.  The CMockery framework is located in `src/test/unit` (has a README.txt) and the actual tests are in their respective `src/backend/<module>/test/ directory. You can run all the unit tests by running `make unittest-check` in the top-level Greenplum directory or by going to an individual test directory and running `make check` (you can also run the individual Makefile targets from the test's Makefile).

When the test fails, you'll need to look at the *_test.c file and update accordingly. Sometimes, you will need to utilize the debugger to see what is happening. For example:  
```
lldb cdbappendonlyxlog.t
> b file_test.c:<line number> // put breakpoint on a single unit test
> run
```

## gpMgmt Python
We use the Python unittest2 framework along with PyMock. The tests are found in `gpMgmt/bin/*/test_*.py`. The ones that are named `test_unit*.py` are pure unit tests while the `test_cluster*.py` ones require a running Greenplum cluster.  To run the tests, you can do the following:  
```
In gpMgmt/bin/:

1. make check
This will try to install all the Python unit test stuff... even if you already have it installed.

2. python -m unittest discover --verbose -s `pwd`/gppylib -p "test_unit_*.py"
This is the preferred way of running since you can give individual test names and/or regex without the unnecessary bloat of always installing Python modules and using the weird gpunit runner. NOTE: This is Greenplum Developer Jimmy Yih's personal opinion.
```

# make installcheck-world

# gpMgmt Python Behave
# The list of recent projects of the app is in the settings folder of the user. Tests have their own.
withr::local_envvar(R_USER_CONFIG_DIR = withr::local_tempdir(.local_envir = testthat::teardown_env()), .local_envir = testthat::teardown_env())

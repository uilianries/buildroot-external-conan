AC_INIT([hello-autotools], [0.1.0])
AM_INIT_AUTOMAKE([foreign])
AC_PROG_CC
AC_CHECK_HEADER([zlib.h], [], [AC_MSG_ERROR([zlib.h not found])])
AC_SEARCH_LIBS([zlibVersion], [z], [], [AC_MSG_ERROR([zlib not found])])
AC_CONFIG_FILES([Makefile])
AC_OUTPUT

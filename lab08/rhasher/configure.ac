AC_INIT([rhasher],[1.0],[student@example.invalid])
AC_CONFIG_SRCDIR([rhasher.c])
AC_CONFIG_HEADERS([config.h])
AM_INIT_AUTOMAKE([foreign])
AC_PROG_CC
AC_CHECK_LIB([rhash],[rhash_msg],[],[AC_MSG_ERROR([librhash required])])
AC_CHECK_LIB([readline],[readline],[AC_DEFINE([HAVE_READLINE],[1],[Readline available])],[])
AC_CONFIG_FILES([Makefile])
AC_OUTPUT
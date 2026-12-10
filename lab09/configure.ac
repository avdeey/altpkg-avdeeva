AC_INIT([inventory-lab09], [1.0], [], [inventory-lab09])
AM_INIT_AUTOMAKE([foreign])
AC_CONFIG_SRCDIR([src/main.c])
AC_CONFIG_HEADERS([config.h])
AC_PROG_CC
ALL_LINGUAS="ru"
AM_GNU_GETTEXT([external])
AM_GNU_GETTEXT_REQUIRE_VERSION([0.21])
AC_ARG_ENABLE([summary],
  [AS_HELP_STRING([--enable-summary], [print inspection summary status])],
  [], [enable_summary=no])
AS_CASE([$enable_summary], [yes|no], [],
  [AC_MSG_ERROR([--enable-summary accepts yes or no])])
AS_IF([test "x$enable_summary" = xyes],
  [AC_DEFINE([ENABLE_SUMMARY], [1], [Print inspection summary status])])
AC_CONFIG_FILES([Makefile src/Makefile po/Makefile.in])
AC_OUTPUT

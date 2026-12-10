Name: keyscan
Version: 1.0
Release: alt1
Source0: keyscan-%version.tar
Summary: ncurses keyboard display
License: GPL-2.0-or-later
Group: Development/Other
Packager: Avdeeva <avdeeva@altlinux.org>
BuildRequires: autoconf
BuildRequires: automake
BuildRequires: gcc
BuildRequires: libncurses-devel

%description
Simple ncurses key event viewer.

%def_enable keypad

%prep
%setup -q

%build
%autoreconf
%configure %{subst_enable keypad}
%make_build

%check
%make_build check

%install
%makeinstall_std

%files
%_bindir/keyscan

%changelog
* Thu Dec 10 2026 Avdeeva <avdeeva@altlinux.org> 1.0-alt1
- Initial build.

Name: altpkg-lab07-trace
Version: 1.0
Release: alt1
Summary: Lab07 tracing demonstration programs
License: GPL-3.0-or-later
Group: Development/Other
BuildRequires: gcc
BuildRequires: glibc-devel
BuildRequires: make
BuildRequires: strace
Source0: %name-%version.tar
%description
Programs for tracing and testing system calls.
%prep
%setup -q
%build
%make_build -C sources
%check
%make_build -C sources check
%install
install -Dpm0755 sources/movefile %buildroot%{_bindir}/movefile
install -Dpm0755 sources/task7-signals %buildroot%{_bindir}/task7-signals
%files
%{_bindir}/movefile
%{_bindir}/task7-signals

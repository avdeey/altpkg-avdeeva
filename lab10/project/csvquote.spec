Name: csvquote
Version: 0.1.5
Release: alt1
Summary: Protect embedded delimiters in CSV streams
License: MIT
Group: Text tools
URL: https://github.com/dbro/csvquote
Packager: Tatiana Avdeeva <avdeeva@altlinux.org>
Source0: %name-%version.tar.gz
Source1: csvquote-check.sh
Patch0: 0001-build-flags.patch
Patch1: 0002-destdir.patch
Patch2: 0003-csvheader.patch
Patch3: 0004-test-exit.patch
BuildRequires: gcc, make, diffutils
Requires: coreutils

%description
Csvquote protects embedded field delimiters and record separators
in quoted CSV fields so that standard Unix text tools can process
the stream. Csvheader prints CSV field numbers and labels.

%prep
%setup
%autopatch -p1

%build
%make_build CFLAGS="%optflags"

%install
%makeinstall_std BINDIR=%_bindir

%check
%make_build test
bash %SOURCE1 "$PWD/csvquote" "$PWD/csvheader"

%files
%_bindir/csvquote
%_bindir/csvheader
%doc README.md LICENSE.md

%changelog
* Fri Dec 11 2026 Tatiana Avdeeva <avdeeva@altlinux.org> 0.1.5-alt1
- Package csvquote for ALT Linux p11.

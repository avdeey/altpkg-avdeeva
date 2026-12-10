Name: regex-tools
Version: 1.0
Release: alt1
Summary: POSIX regex practice utilities
License: MIT
Group: Development/Tools
Source0: %name-%version.tar
BuildRequires: gcc
BuildRequires: make

%description
POSIX regex search and replacement tools.

%prep
%setup -q
%build
%make_build CFLAGS="%{optflags} -Wall -Wextra -std=c11"
%check
%make_build check CFLAGS="%{optflags} -Wall -Wextra -std=c11"
%install
install -D -m 0755 re-search %buildroot%_bindir/re-search
install -D -m 0755 re-replace %buildroot%_bindir/re-replace
%files
%_bindir/re-search
%_bindir/re-replace
%changelog
* Wed Dec 02 2026 Avdeeva <avdeeva@altlinux.org> 1.0-alt1
- Initial package

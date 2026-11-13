Name: altpkg-avdeeva-show
Version: 1.0
Release: alt1
Summary: Text file pager for the terminal
License: MIT
Group: Text tools
Source0: %name-%version.tar.gz
BuildRequires: gcc make libncurses-devel

%description
Show reads a text file and displays it one page at a time using ncurses.
Press Space to advance and q to quit.

%prep
%setup -q

%build
%make_build CFLAGS="%optflags -g"

%install
install -Dm755 Show %buildroot%_bindir/Show

%files
%_bindir/Show

%changelog
* Fri Nov 13 2026 Avdeeva <avdeeva@altlinux.org> 1.0-alt1
- Initial package.

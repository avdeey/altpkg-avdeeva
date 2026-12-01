Name: avdeeva-todo
Version: 1.0
Release: alt1
Summary: Task list for the terminal
License: MIT
Group: Office
BuildArch: noarch
Packager: Avdeeva <avdeeva@altlinux.org>
Source0: avdeeva-todo

%description
A simple task list with command-line operations and a dialog menu.

%install
install -D -m755 %SOURCE0 %buildroot%_bindir/%name

%files
%_bindir/%name

%changelog
* Fri Nov 13 2026 Avdeeva <avdeeva@altlinux.org> 1.0-alt1
- Initial package.

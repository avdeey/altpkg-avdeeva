Name: lab10-patchdemo
Version: 1.0
Release: alt2
Summary: Teaching program for applying RPM patches
Packager: Tatiana Avdeeva <avdeeva@altlinux.org>
License: MIT
Group: Development/Other
Source0: %name-%version.tar
Patch0: status.patch
BuildRequires: gcc, make

%description
A teaching example that prints the status of an RPM patch experiment.

%prep
%setup
%autopatch -p1

%build
%make_build CFLAGS="%optflags"

%install
%makeinstall_std bindir=%_bindir

%files
%_bindir/%name

%changelog
* Fri Dec 11 2026 Tatiana Avdeeva <avdeeva@altlinux.org> 1.0-alt2
- Apply the teaching patch.
* Fri Dec 11 2026 Tatiana Avdeeva <avdeeva@altlinux.org> 1.0-alt1
- Initial teaching package.

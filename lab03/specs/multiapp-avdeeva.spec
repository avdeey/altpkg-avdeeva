Name:           multiapp-avdeeva
Version:        1.0
Release:        alt2
Summary:        Multi-file build example with static and shared libraries
Packager: Avdeeva <avdeeva@altlinux.org>
License:        MIT
Group:          Development/Other
Source0:        %{name}-%{version}.tar.gz
BuildRequires:  gcc
BuildRequires:  make
BuildRequires:  binutils

%description
A small multi-file C program used to demonstrate compilation, static and
shared libraries, and functional testing.

%prep
%setup -q

%build
%make_build multiapp-static multiapp-shared

%install
mkdir -p %{buildroot}%{_bindir}
mkdir -p %{buildroot}%{_libdir}
install -pm755 multiapp-static %{buildroot}%{_bindir}/multiapp-static
install -pm755 multiapp-shared %{buildroot}%{_bindir}/multiapp-shared
install -pm755 libmessage.so %{buildroot}%{_libdir}/libmessage.so



%files
%{_bindir}/multiapp-static
%{_bindir}/multiapp-shared
%{_libdir}/libmessage.so

%changelog
* Fri Nov 13 2026 Avdeeva <avdeeva@altlinux.org> 1.0-alt2
- Initial laboratory package.

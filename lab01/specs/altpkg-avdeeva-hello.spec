Name:           altpkg-avdeeva-hello
Version:        1.0
Release:        1
Summary:        Hello-пакет для лабораторной работы
License:        MIT
Group:          Development/Other
BuildArch:      noarch
Source0:        %name-%version.sh

%description
Выводит строку с фамилией, группой и номером работы.

%prep

%build

%install
install -D -m 0755 %SOURCE0 %buildroot%_bindir/%name

%files
%_bindir/%name

%changelog
* Mon Jan 01 2024 Авдеева <t.avdey.01@yandex.ru> - 1.0-1
- Initial package

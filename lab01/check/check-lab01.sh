#!/bin/bash
set -u

cd "$(dirname "$0")/../.." || exit 1

PASS=0
FAIL=0

check() {
    local name="$1"
    shift
    if "$@" >/dev/null 2>&1; then
        echo "PASS: $name"
        PASS=$((PASS+1))
    else
        echo "FAIL: $name"
        FAIL=$((FAIL+1))
    fi
}

echo "=== Функциональные проверки ЛР1 ==="
echo

check "Z2.1: apt-repo содержит ветку p11" \
    bash -c 'apt-repo 2>/dev/null | grep -q "p11"'

check "Z2.2: rpm -q по каждому пакету курса → код 0" \
    bash -c '
        for p in rpm-build rpmdevtools hasher hasher-priv git-core \
                 openssh-clients gcc make tree diffutils coreutils; do
            rpm -q "$p" >/dev/null || exit 1
        done
    '

check "Z2.3: hasher-privd enabled" \
    bash -c '[ "$(systemctl is-enabled hasher-privd 2>/dev/null)" = "enabled" ]'
check "Z2.3: hasher-privd active" \
    bash -c '[ "$(systemctl is-active hasher-privd 2>/dev/null)" = "active" ]'

check "Z2.4: env/repos.txt непуст" \
    bash -c '[ -s lab01/env/repos.txt ]'
check "Z2.4: env/host-packages.txt непуст" \
    bash -c '[ -s lab01/env/host-packages.txt ]'
check "Z2.4: число строк host-packages = rpm -qa | wc -l" \
    bash -c '[ "$(wc -l < lab01/env/host-packages.txt)" -eq "$(rpm -qa | wc -l)" ]'

check "Z3.5: zlib-devel содержит ≥1 заголовок .h" \
    bash -c '[ "$(rpm -ql zlib-devel | grep -c "\.h$")" -ge 1 ]'

check "Z3.6: zlib-devel содержит ≥1 .so-ссылку" \
    bash -c '[ "$(rpm -ql zlib-devel | grep -c "\.so$")" -ge 1 ]'

check "Z3.7: rpm -qf заголовка → zlib-devel" \
    bash -c '
        h=$(rpm -ql zlib-devel | grep "\.h$" | head -1)
        rpm -qf "$h" | grep -q "^zlib-devel"
    '

check "Z3.8: whatprovides zlib → zlib" \
    bash -c 'rpm -q --whatprovides zlib | grep -q "^zlib-"'

check "Z3.9: requires зафиксированы в логах" \
    bash -c 'test -s lab01/logs/zlib-requires.txt'
check "Z3.9: provides зафиксированы в логах" \
    bash -c 'test -s lab01/logs/zlib-provides.txt'

check "Z4.10: id содержит hashman + user_a + user_b" \
    bash -c 'id | grep -q hashman && id | grep -q user_a && id | grep -q user_b'

check "Z4.11: журнал hsh --init сохранён" \
    bash -c 'test -s lab01/logs/hasher-init.log'

check "Z4.12: журнал init содержит установку пакетов" \
    bash -c 'grep -q "installed" lab01/logs/hasher-init.log'

check "Z4.12: дерево RPM создано (BUILD SOURCES SPECS RPMS SRPMS)" \
    bash -c '
        for d in BUILD SOURCES SPECS RPMS SRPMS; do
            [ -d ~/hasher/chroot/usr/src/RPM/$d ] || exit 1
        done
    '

check "Z4.13: builder и rooter — разные пользователи" \
    bash -c '
        b=$(getent passwd user_b | cut -d: -f1)
        r=$(getent passwd user_a | cut -d: -f1)
        [ -n "$b" ] && [ -n "$r" ] && [ "$b" != "$r" ]
    '

check "Z4.14: в окружении есть дерево RPM (BUILD..SRPMS)" \
    bash -c '[ -d ~/hasher/chroot/usr/src/RPM/SRPMS ]'

check "Z4.15: tree установлен в окружении (which → путь)" \
    bash -c '[ -x ~/hasher/chroot/usr/bin/tree ]'

check "Z5.16: сборка создала RPMS" \
    bash -c 'grep -q "Wrote:.*RPMS" lab01/logs/empty-build.log'
check "Z5.16: сборка создала SRPMS" \
    bash -c 'grep -q "Wrote:.*SRPMS" lab01/logs/empty-build.log'

check "Z5.17: rpm -qpl пустого пакета пуст" \
    bash -c '
        p=$(find ~/hasher/repo ~/rpmbuild/RPMS -name "altpkg-avdeeva-empty-1.0-1.noarch.rpm" 2>/dev/null | head -1)
        [ -n "$p" ] && [ -z "$(rpm -qpl "$p")" ]
    '

check "Z5.18: rpm -qpi пустого содержит Name/Version/Release/License" \
    bash -c '
        p=$(find ~/hasher/repo ~/rpmbuild/RPMS -name "altpkg-avdeeva-empty-1.0-1.noarch.rpm" 2>/dev/null | head -1)
        [ -n "$p" ] || exit 1
        rpm -qpi "$p" | grep -q "^Name.*altpkg-avdeeva-empty" &&
        rpm -qpi "$p" | grep -q "^Version.*1.0" &&
        rpm -qpi "$p" | grep -q "^Release.*1" &&
        rpm -qpi "$p" | grep -q "^License.*MIT"
    '

check "Z5.19: rpm -q находит, which не находит (лог)" \
    bash -c 'test -s lab01/logs/empty-install.log'

check "Z6.20: ровно один файл в пакете" \
    bash -c '
        p=$(find ~/hasher/repo -name "altpkg-avdeeva-hello-1.0-1.noarch.rpm" | head -1)
        [ -n "$p" ] && [ "$(rpm -qpl "$p" | wc -l)" -eq 1 ]
    '
check "Z6.20: файл в стандартном каталоге /usr/bin" \
    bash -c '
        p=$(find ~/hasher/repo -name "altpkg-avdeeva-hello-1.0-1.noarch.rpm" | head -1)
        rpm -qpl "$p" | grep -q "^/usr/bin/"
    '

check "Z6.21: эталон вывода сохранён" \
    bash -c 'test -s lab01/check/expected.txt'
check "Z6.21: diff вывода с эталоном (лог)" \
    bash -c 'test -f lab01/logs/hello-diff.txt'

check "Z6.22: requires зафиксированы (rpm -qp --requires)" \
    bash -c 'test -s lab01/logs/hello-requires.txt'

check "Z6.23: в spec нет явных Requires/BuildRequires" \
    bash -c '! grep -qE "^(Requires|BuildRequires):" lab01/specs/altpkg-avdeeva-hello.spec'

check "Z6.24: лог удаления пакета сохранён" \
    bash -c 'test -s lab01/logs/hello-remove-check.txt'
check "Z6.24: в логе зафиксирован rc=1 от which" \
    bash -c 'grep -q "rc=1" lab01/logs/hello-remove-check.txt'
check "Z6.24: в логе зафиксирован rc=127 от повторного запуска" \
    bash -c 'grep -q "rc=127" lab01/logs/hello-remove-check.txt'

check "Z7.25: пакет автосборки существует в repo hasher" \
    bash -c 'find ~/hasher/repo -name "altpkg-avdeeva-hello-1.0-1.noarch.rpm" | grep -q .'
check "Z7.25: журнал автосборки содержит Wrote" \
    bash -c 'grep -q "Wrote:" lab01/logs/hasher-auto-build.log'

check "Z7.26: diff перечней файлов ручного и авто — без различий" \
    bash -c '
        m=$(find ~/rpmbuild/RPMS -name "altpkg-avdeeva-hello-1.0-1.noarch.rpm" | head -1)
        a=$(find ~/hasher/repo -name "altpkg-avdeeva-hello-1.0-1.noarch.rpm" | head -1)
        [ -n "$m" ] && [ -n "$a" ] && \
        diff <(rpm -qpl "$m" | sort) <(rpm -qpl "$a" | sort)
    '

check "Z7.27: sha256 исходников из обоих пакетов совпадают" \
    bash -c '
        m=$(find ~/rpmbuild/RPMS -name "altpkg-avdeeva-hello-1.0-1.noarch.rpm" | head -1)
        a=$(find ~/hasher/repo -name "altpkg-avdeeva-hello-1.0-1.noarch.rpm" | head -1)
        [ -n "$m" ] && [ -n "$a" ] || exit 1
        rm -rf /tmp/_m /tmp/_a; mkdir -p /tmp/_m /tmp/_a
        (cd /tmp/_m && rpm2cpio "$m" | cpio -idm 2>/dev/null)
        (cd /tmp/_a && rpm2cpio "$a" | cpio -idm 2>/dev/null)
        diff <(sha256sum /tmp/_m/usr/bin/altpkg-avdeeva-hello | cut -d" " -f1) \
             <(sha256sum /tmp/_a/usr/bin/altpkg-avdeeva-hello | cut -d" " -f1)
    '

check "Z7.28: пакетов в hasher меньше, чем в хосте" \
    bash -c '
        [ -s lab01/logs/host-pkgs.txt ] && [ -s lab01/logs/hasher-pkgs.txt ] && \
        [ "$(wc -l < lab01/logs/hasher-pkgs.txt)" -lt "$(wc -l < lab01/logs/host-pkgs.txt)" ]
    '

check "Z7.29: only-host непуст (comm -23)" \
    bash -c 'test -s lab01/logs/only-host.txt'
check "Z7.29: only-host содержит инструментальные пакеты" \
    bash -c 'grep -qE "^(git-core|hasher|hasher-priv|rpm-build|rpmdevtools|vim-console|tree|diffutils|openssh-clients)-" lab01/logs/only-host.txt'

echo
echo "-----------------------------"
echo "PASS: $PASS  FAIL: $FAIL"

[ "$FAIL" -eq 0 ]

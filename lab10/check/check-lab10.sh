#!/usr/bin/env bash
# Run offline, network and Hasher checks for Lab 10.
set -u
export LC_ALL=C
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd) || exit 1
scratch=$(mktemp -d) || exit 1
trap 'rm -rf -- "$scratch"' EXIT
passed=0
failed=0
check() {
    local description=$1
    shift
    if (cd "$scratch" && "$@"); then
        printf 'PASS %s\n' "$description"
        ((passed+=1))
    else
        printf 'FAIL %s\n' "$description"
        ((failed+=1))
    fi
}
formats() {
    local format option rc
    for format in normal editor context unified; do
        case $format in
            normal) option=() ;;
            editor) option=(-e) ;;
            context) option=(-c) ;;
            unified) option=(-u) ;;
        esac
        rc=0
        diff "${option[@]}" original.txt one.txt > actual.diff || rc=$?
        [[ $rc == 1 ]] || return 1
        # A fresh clone has different file timestamps.
        if [[ $format == context || $format == unified ]]; then
            sed -E '1,2s/\t.*$//' actual.diff > actual.normalized &&
                sed -E '1,2s/\t.*$//' "$format.diff" > expected.normalized &&
                cmp actual.normalized expected.normalized || return 1
        else
            cmp actual.diff "$format.diff" || return 1
        fi
    done
}
roundtrip() {
    cp "$1" work.txt &&
        patch --batch --forward -p0 < "$2" &&
        cmp work.txt "$3" &&
        patch --batch -R -p0 < "$2" &&
        cmp work.txt "$1"
}
two_hunks() {
    [[ $(grep -c '^@@ ' "$1") == 2 ]]
}
exact() {
    cp original.txt work.txt &&
        patch --batch --verbose -p0 < combined.patch > actual.log &&
        ! grep -Eq 'with fuzz|offset' actual.log &&
        cmp work.txt exact.expected
}
fuzzy() {
    cp shifted.txt work.txt &&
        patch --batch --verbose -p0 < combined.patch > actual.log &&
        grep -Eq 'with fuzz.*offset' actual.log &&
        cmp work.txt shifted.expected
}
reject() {
    local rc=0
    cp broken.txt work.txt || return 1
    rm -f work.txt.rej
    patch --batch --verbose -p0 < combined.patch || rc=$?
    [[ $rc == 1 ]] &&
        cmp work.txt.rej rejected.rej &&
        sed 's/^setting 08: default$/setting 08: enabled/' work.txt > actual.txt &&
        cmp actual.txt repaired.expected &&
        cmp actual.txt repaired.txt
}
backup() {
    local before after
    cp original.txt work.txt &&
        before=$(sha256sum work.txt) &&
        patch --batch --dry-run -p0 < combined.patch &&
        after=$(sha256sum work.txt) &&
        [[ $before == "$after" ]] &&
        patch --batch -b -p0 < combined.patch &&
        cmp work.txt.orig original.txt &&
        cmp work.txt exact.expected
}
exercise1=$root/patchlab/01
exercise2=$root/patchlab/02
run_in_copy() {
    local source=$1
    shift
    local dir
    dir=$(mktemp -d "$scratch/case.XXXXXXXX") &&
        cp -a "$source"/. "$dir/" &&
        cd "$dir" &&
        "$@"
}
check '1: four diff formats' run_in_copy "$exercise1" formats
check '1: exactly two hunks' two_hunks "$exercise1/two.patch"
check '1: forward and reverse patch' roundtrip "$exercise1/original.txt" "$exercise1/two.patch" "$exercise1/two.txt"
check '2: exact application' run_in_copy "$exercise2" exact
check '2: fuzz and offset' run_in_copy "$exercise2" fuzzy
check '2: rejection and repair' run_in_copy "$exercise2" reject
check '2: dry run and backup' run_in_copy "$exercise2" backup
patch_sequence() {
    combinediff AB.patch BC.patch > actual-ac.patch &&
        combinediff actual-ac.patch CD.patch > actual-ad.patch &&
        cp A.txt work.txt &&
        patch --batch -p0 < actual-ac.patch &&
        cmp work.txt C.txt &&
        cp work.txt combined.txt &&
        cp A.txt work.txt &&
        patch --batch -p0 < AB.patch &&
        patch --batch -p0 < BC.patch &&
        cmp work.txt combined.txt &&
        cp A.txt work.txt &&
        patch --batch -p0 < actual-ad.patch &&
        cmp work.txt D.txt &&
        ! grep -q TEMP_VALUE actual-ad.patch work.txt
}
transition() {
    interdiff AB.patch alternate.patch > actual.patch &&
        cp B.txt work.txt &&
        patch --batch -p0 < actual.patch &&
        cmp work.txt alternate.txt
}
repair_patch() {
    local rc=0
    cp A.txt work.txt || return 1
    patch --batch --forward -p0 < damaged.patch || rc=$?
    [[ $rc != 0 && -s work.txt.rej ]] &&
        rm work.txt.rej &&
        rediff rediff-base.patch rediff-edited.patch > actual.patch &&
        cmp actual.patch fixed.patch &&
        cp A.txt work.txt &&
        patch --batch --forward -p0 < actual.patch &&
        [[ ! -e work.txt.rej ]] &&
        cmp work.txt rediff.expected
}
filter_patch() {
    lsdiff multi.patch | sort > actual.files &&
        cmp actual.files files.expected &&
        filterdiff -i work.txt multi.patch > actual.patch &&
        cp A.txt work.txt &&
        cp options.txt options.original &&
        patch --batch -p0 < actual.patch &&
        cmp work.txt B.txt &&
        cmp options.txt options.original
}
git_apply_checks() {
    git init -q repo &&
        grep -q '^diff --git a/work.txt b/work.txt$' change.patch &&
        grep -q '^index ' change.patch &&
        grep -q '^new file mode ' change.patch &&
        ! grep -q '^diff --git ' ordinary.diff &&
        cp original.txt repo/work.txt &&
        git -C repo apply "$PWD/change.patch" &&
        cmp repo/work.txt changed.txt &&
        cmp repo/notes.txt notes.txt &&
        rm repo/notes.txt &&
        cp shifted.txt repo/work.txt &&
        ! git -C repo apply --check "$PWD/change.patch" &&
        patch --batch --verbose -d repo -p1 < change.patch > actual.log &&
        grep -q 'with fuzz' actual.log &&
        cmp repo/work.txt shifted.expected &&
        cmp repo/notes.txt notes.txt
}
git_mail_checks() {
    git init -q replay &&
        cp original.txt replay/work.txt &&
        git -C replay add work.txt &&
        git -C replay -c user.name='Lab test' -c user.email=lab-test@example.invalid -c commit.gpgsign=false commit -qm Base &&
        git -C replay -c user.name='Lab test' -c user.email=lab-test@example.invalid -c commit.gpgsign=false am "$PWD"/mail/*.patch &&
        git -C replay log --reverse --format='%an <%ae> %aI%n%B' HEAD~3..HEAD > actual.history &&
        cmp actual.history history.expected
}
rpm_source_patch() {
    local rc=0
    grep -q '^%autopatch -p1$' lab10-patchdemo.spec &&
        grep -q '^Patch0: status.patch$' lab10-patchdemo.spec &&
        grep -q '^copy: status.patch$' gear.rules &&
        cp -a original-src work || return 1
    patch --dry-run --batch -d work -p0 < status.patch || rc=$?
    [[ $rc != 0 ]] &&
        diff -r original-src work &&
        patch --batch --forward -d work -p1 < status.patch &&
        make -C work &&
        work/lab10-patchdemo > actual.txt &&
        cmp actual.txt changed.expected
}
check '3: combinediff and cancelled change' run_in_copy "$root/patchlab/03" patch_sequence
check '3: interdiff' run_in_copy "$root/patchlab/03" transition
check '3: reject and rediff' run_in_copy "$root/patchlab/03" repair_patch
check '3: lsdiff and filterdiff' run_in_copy "$root/patchlab/03" filter_patch
check '4: Git patch and strict context' run_in_copy "$root/patchlab/04" git_apply_checks
check '4: format-patch and am metadata' run_in_copy "$root/patchlab/04" git_mail_checks
check '5: source patch and strip level' run_in_copy "$root/patchlab/05" rpm_source_patch
# The network and Hasher groups are optional only if the corresponding
# resources are unavailable. A failed operation inside an available group
# propagates as a failure.
skipped=0
skip() {
    printf 'SKIP %s\n' "$1"
    ((skipped+=1))
}
hasher_ready() {
    command -v gear-hsh >/dev/null &&
        command -v hsh-run >/dev/null &&
        command -v hsh-install >/dev/null &&
        command -v rpm >/dev/null &&
        id -nG | tr ' ' '\n' | grep -Fxq hashman &&
        [[ -d $hasher_base && -w $hasher_base ]]
}
project_details() {
    grep -Fq 'v0.1.5' "$root/project/csvquote.md" &&
        grep -Fq 'MIT' "$root/project/csvquote.md" &&
        grep -Fq 'Сборочная' "$root/project/csvquote.md" &&
        grep -q '^INITIAL_BUILD_RC=0$' "$root/logs/06-trial-resume.log" &&
        grep -q '^UPSTREAM_STAGED_INSTALL_RC=2$' "$root/logs/06-trial-resume.log"
}
gear_integrity() {
    local repo=$1 patch_file archive=$root/project/csvquote-v0.1.5.tar.gz
    grep -Eq '^License:[[:space:]]+MIT$' "$repo/csvquote.spec" || return 1
    printf '%s  %s\n' '2e83c902f33efccaec55707b025c6da5367f786d5a117eaf386a6e17741b9d40' "$archive" | sha256sum -c || return 1
    mkdir original applied || return 1
    tar -xzf "$archive" --strip-components=1 -C original &&
        diff -r original "$repo/upstream" &&
        cp -a original/. applied/ || return 1
    for patch_file in "$repo"/000*.patch; do
        patch --batch --forward -d applied -p1 < "$patch_file" || return 1
    done
    make -C applied &&
        make -C applied test &&
        bash "$repo/csvquote-check.sh" "$PWD/applied/csvquote" "$PWD/applied/csvheader"
}
build_rpm() {
    local repo=$1 name=$2 phase=$3
    shift 3
    mkdir -p "$hasher_run/$name-$phase" "$hasher_run/rpm-$phase" &&
        (cd "$repo" && gear-hsh --verbose --workdir="$hasher_run/$name-$phase" --repo-bin="$hasher_run/rpm-$phase" "$@")
}
verify_teaching_rpms() {
    local bundle=$root/patchlab/05/teaching.bundle stage pack rpm_file rc
    local opts=()
    if [[ -n ${LAB10_APT_CONFIG:-} ]]; then opts=(--apt-config="$LAB10_APT_CONFIG"); fi
    [[ -s $bundle ]] || return 1
    for stage in original wrong changed; do
        git clone --quiet --branch "teaching-$stage" "$bundle" "teaching-$stage" || return 1
    done
    diff -r teaching-original/src teaching-changed/src || return 1
    for stage in original wrong changed; do
        rc=0
        build_rpm "$PWD/teaching-$stage" teaching "$stage" "${opts[@]}" > "teaching-$stage.log" 2>&1 || rc=$?
        if [[ $stage == wrong ]]; then
            if ((rc == 0)) || ! grep -Ei 'can.t find file to patch|no file to patch' "teaching-$stage.log"; then
                tail -n 25 "teaching-$stage.log"
                return 1
            fi
            continue
        fi
        if ((rc != 0)); then
            tail -n 25 "teaching-$stage.log"
            return 1
        fi
        pack=$hasher_run/teaching-install-$stage
        rpm_file=$(find "$hasher_run/rpm-$stage" -name 'lab10-patchdemo-1.0-alt*.x86_64.rpm' -print -quit)
        [[ -s $rpm_file ]] &&
            mkdir "$pack" &&
            hsh --initroot-only --workdir="$pack" "${opts[@]}" &&
            hsh-install --workdir="$pack" "$rpm_file" &&
            hsh-run --workdir="$pack" -- lab10-patchdemo > "teaching-$stage.actual" &&
            cmp "teaching-$stage.actual" "$root/patchlab/05/$stage.expected" || return 1
    done
}
verify_csvquote_rpms() {
    local repo=$1 rpm_file repeat_file
    local opts=()
    if [[ -n ${LAB10_APT_CONFIG:-} ]]; then opts=(--apt-config="$LAB10_APT_CONFIG"); fi
    git clone --quiet "$repo" repeat &&
        build_rpm "$repo" csvquote first "${opts[@]}" &&
        build_rpm "$PWD/repeat" csvquote repeat "${opts[@]}" || return 1
    rpm_file=$(find "$hasher_run/rpm-first" -name 'csvquote-0.1.5-alt*.x86_64.rpm' -print -quit)
    repeat_file=$(find "$hasher_run/rpm-repeat" -name 'csvquote-0.1.5-alt*.x86_64.rpm' -print -quit)
    [[ -s $rpm_file && -s $repeat_file ]] &&
        rpm -qp --qf '%{NAME} %{VERSION} %{RELEASE}\n' "$rpm_file" > first.nvr &&
        rpm -qp --qf '%{NAME} %{VERSION} %{RELEASE}\n' "$repeat_file" > repeat.nvr &&
        cmp first.nvr repeat.nvr &&
        rpm -qpl "$repeat_file" > rpm.files &&
        grep -Fxq /usr/bin/csvquote rpm.files &&
        grep -Fxq /usr/bin/csvheader rpm.files &&
        grep -Eq '^/usr/share/doc/.*/LICENSE\.md$' rpm.files &&
        mkdir "$hasher_run/csvquote-install" &&
        hsh --initroot-only --workdir="$hasher_run/csvquote-install" "${opts[@]}" &&
        hsh-install --workdir="$hasher_run/csvquote-install" "$repeat_file" &&
        hsh-run --workdir="$hasher_run/csvquote-install" -- bash -s -- /usr/bin/csvquote /usr/bin/csvheader < "$repo/csvquote-check.sh"
}
if [[ ${LAB10_OFFLINE_ONLY:-0} != 1 ]]; then
    check '6: project, licence, dependencies and trial diagnostics' project_details
    printf '\nNetwork checks\n'
    if [[ -x $root/check/fresh-index.sh ]] && command -v apt-cache >/dev/null; then
        index_rc=0
        bash "$root/check/fresh-index.sh" --assert-absent > "$scratch/index.log" 2>&1 || index_rc=$?
        if ((index_rc == 75)); then
            cat "$scratch/index.log"
            skip '6: current ALT package index could not be downloaded'
        else
            check '6: csvquote missing from fresh ALT indices' test "$index_rc" -eq 0
        fi
    else
        skip '6: ALT APT index tools unavailable'
    fi
    gear_repo=${LAB10_GEAR_REPO:-}
    if [[ -z $gear_repo ]]; then
        remote=https://github.com/avdeey/csvquote-gear-lab10
        if GIT_TERMINAL_PROMPT=0 git ls-remote --exit-code "$remote" refs/heads/packaging >/dev/null 2>&1; then
            check '6: clone the GEAR repository' git clone --quiet --branch packaging "$remote" "$scratch/project-gear"
            gear_repo=$scratch/project-gear
        else
            skip '6: public GEAR repository unavailable'
        fi
    fi
    if [[ -n $gear_repo ]]; then
        gear_repo=$(realpath "$gear_repo") || exit 1
        check '6–7: pristine upstream, ordered patches and functional checks' gear_integrity "$gear_repo"
    fi
    printf '\nHasher checks\n'
    hasher_base=${LAB10_HASHER_ROOT:-$HOME/.tmp/.private}
    if hasher_ready; then
        hasher_run=$(mktemp -d "$hasher_base/lab10-check.XXXXXXXX") || exit 1
        printf 'Hasher logs and workdirs: %s\n' "$hasher_run"
        check '5: negative RPM build, two successful builds and installed outputs' verify_teaching_rpms
        if [[ -n $gear_repo ]]; then
            check '7: build, fresh clone rebuild, install and functional check' verify_csvquote_rpms "$gear_repo"
        else
            skip '7: GEAR sources unavailable'
        fi
    else
        skip '5 and 7: Hasher tools, user registration or work directory unavailable'
    fi
fi
printf 'PASS=%d FAIL=%d SKIP=%d\n' "$passed" "$failed" "$skipped"
((failed == 0))

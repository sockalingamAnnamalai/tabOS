#!/usr/bin/env bash
# Static checks that need no image: shell lint, python syntax, firewall syntax, unit files.
set -uo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd); cd "$ROOT" || exit 1
fails=0
run() { local d="$1"; shift; if "$@"; then echo "  [PASS] $d"; else echo "  [FAIL] $d"; fails=$((fails+1)); fi; }
mapfile -t shells < <(grep -rlE '^#!.*(bash|/sh)' build_files system_files tests tools 2>/dev/null; ls build_files/*.sh)
run "shellcheck (${#shells[@]} files)" shellcheck -S warning -x "${shells[@]}"
run "python syntax: selftest" python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' system_files/usr/libexec/sgo/sgo-android-selftest
if [ "$(id -u)" = 0 ]; then
    run "nftables syntax (kernel dry run)" nft -c -f system_files/usr/share/sgo/firewall/sgo.nft
else
    echo "  [SKIP] nftables syntax needs root"
fi
run "executable bits on scripts" bash -c '! find system_files/usr/libexec system_files/usr/bin build_files -type f ! -perm -u+x | grep .'
run "no secrets committed" bash -c '! grep -rIlE "(BEGIN (RSA|OPENSSH|EC) PRIVATE KEY|password *= *\"[^\"]+\")" --exclude-dir=.git . | grep .'
run "polkit installer rule is limited to sgo-install@<disk>" grep -qF '/^sgo-install@[a-z0-9]+\.service$/' system_files/usr/share/polkit-1/rules.d/50-sgo.rules
run "python syntax: VM screenshot helper" python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' tests/vm/screendump.py
run "polkit update rule is limited to sgo-update@find/apply" grep -qF '/^sgo-update@(find|apply)\.service$/' system_files/usr/share/polkit-1/rules.d/50-sgo.rules
run "polkit pkexec rule is limited to the PIN helper" bash -c '[ "$(grep -c "org.freedesktop.policykit.exec" system_files/usr/share/polkit-1/rules.d/50-sgo.rules)" = 1 ] && grep -qF "action.lookup(\"program\") === \"/usr/libexec/sgo/sgo-pin-root\"" system_files/usr/share/polkit-1/rules.d/50-sgo.rules'
run "PIN helper never logs PINs" bash -c '! grep -nE "echo .*\\\$(old|new)|logger" system_files/usr/libexec/sgo/sgo-pin-root'
run "polkit rules allow only start of sgo units" grep -q 'action.lookup("verb") === "start"' system_files/usr/share/polkit-1/rules.d/50-sgo.rules
[ "$fails" -eq 0 ] && echo "STATIC CHECKS: ALL PASSED" || echo "STATIC CHECKS: $fails FAILED"
[ "$fails" -eq 0 ]

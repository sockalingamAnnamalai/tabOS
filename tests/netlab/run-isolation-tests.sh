#!/usr/bin/env bash
# Android network isolation lab test.
#
# Builds a simulated tablet + home network with Linux network namespaces and runs
# the REAL firewall (sgo.nft), guard and self-test from system_files/ against it:
#
#   sgo-android (192.168.240.112) --waydroid0-- sgo-tablet --wlan0-- sgo-router (192.168.50.1, NAS .10)
#                                                   |                     \-- sgo-inet (internet host 9.9.9.9)
#                                                   \--eth1-- sgo-lan2 (home LAN on public-looking 11.22.33.0/24)
#
# Every check is asserted here independently of the self-test's own verdict.
# Requires root, iproute2, nftables, python3, curl. Safe: touches only its own namespaces.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
SYS="$ROOT/system_files"
GUARD="$SYS/usr/libexec/sgo/sgo-android-guard"
SELFTEST="$SYS/usr/libexec/sgo/sgo-android-selftest"
WORK=$(mktemp -d)
export SGO_NFT_FILE="$SYS/usr/share/sgo/firewall/sgo.nft"
export SGO_RUN_DIR="$WORK/run" SGO_NO_SYSTEMD=1 SGO_ANDROID_NETNS=sgo-android SGO_GUARD="$GUARD"
export SGO_INTERNET_URL="http://9.9.9.9/static/hotspot.txt" SGO_INTERNET_EXPECT="OK"
NSS=(sgo-tablet sgo-android sgo-router sgo-inet sgo-lan2)
PASS=0; FAIL=0; PIDS=()

T() { ip netns exec sgo-tablet "$@"; }
A() { ip netns exec sgo-android "$@"; }
R() { ip netns exec sgo-router "$@"; }
I() { ip netns exec sgo-inet "$@"; }
L2() { ip netns exec sgo-lan2 "$@"; }

cleanup() {
    for p in "${PIDS[@]:-}"; do [ -n "$p" ] && kill "$p" 2>/dev/null || true; done
    for n in "${NSS[@]}"; do
        ip netns pids "$n" 2>/dev/null | xargs -r kill 2>/dev/null || true
        ip netns del "$n" 2>/dev/null || true
    done
    rm -rf "$WORK"
}
trap cleanup EXIT

ok()   { PASS=$((PASS+1)); echo "  [PASS] $*"; }
bad()  { FAIL=$((FAIL+1)); echo "  [FAIL] $*"; }
expect_ok()   { local d="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d"; fi; }
expect_fail() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then bad "$d"; else ok "$d"; fi; }
leaks() { T nft -j list chain inet sgo_android leak_detector | python3 -c 'import sys,json;print(sum(e["counter"]["packets"] for i in json.load(sys.stdin)["nftables"] if "rule" in i for e in i["rule"]["expr"] if "counter" in e))'; }

serve_http() { # ns, bind, dir
    ip netns exec "$1" python3 -m http.server 80 --bind "$2" --directory "$3" >/dev/null 2>&1 & PIDS+=($!)
}

echo "== Building lab network"
for n in "${NSS[@]}"; do ip netns del "$n" 2>/dev/null || true; ip netns add "$n"; ip -n "$n" link set lo up; done

# Android <-> tablet bridge (what Waydroid creates)
T ip link add waydroid0 type bridge
T ip addr add 192.168.240.1/24 dev waydroid0
T ip link set waydroid0 up
ip link add vand0 netns sgo-tablet type veth peer name eth0 netns sgo-android
T ip link set vand0 master waydroid0 up
A ip addr add 192.168.240.112/24 dev eth0
A ip link set eth0 up
A ip route add default via 192.168.240.1
# Give Android IPv6 too, so IPv6 enforcement is tested on real packets
T ip -6 addr add fd40::1/64 dev waydroid0 nodad
A ip -6 addr add fd40::112/64 dev eth0 nodad
A ip -6 route add default via fd40::1

# Home Wi-Fi LAN with router and NAS, IPv4 + IPv6 ULA
ip link add wlan0 netns sgo-tablet type veth peer name lan0 netns sgo-router
T ip addr add 192.168.50.23/24 dev wlan0
T ip -6 addr add fd50::23/64 dev wlan0 nodad
T ip link set wlan0 up
T ip route add default via 192.168.50.1
R ip addr add 192.168.50.1/24 dev lan0
R ip addr add 192.168.50.10/24 dev lan0
R ip -6 addr add fd50::1/64 dev lan0 nodad
R ip -6 addr add fd50::10/64 dev lan0 nodad
R ip link set lan0 up
R sysctl -q -w net.ipv4.ip_forward=1

# Router uplink to "the internet"
ip link add wan0 netns sgo-router type veth peer name up0 netns sgo-inet
R ip addr add 10.99.0.2/30 dev wan0; R ip link set wan0 up
R ip route add default via 10.99.0.1
I ip addr add 10.99.0.1/30 dev up0; I ip link set up0 up
I ip addr add 9.9.9.9/32 dev lo
I ip route add 192.168.50.0/24 via 10.99.0.2

# Second home LAN that uses public-looking addresses (not in any private range)
ip link add eth1 netns sgo-tablet type veth peer name lan2 netns sgo-lan2
T ip addr add 11.22.33.23/24 dev eth1; T ip link set eth1 up
L2 ip addr add 11.22.33.10/24 dev lan2; L2 ip link set lan2 up

# Services
mkdir -p "$WORK/www/static" "$WORK/run"
cat > "$WORK/tcp.py" <<'EOF'
import socket, sys
socket.create_connection((sys.argv[1], int(sys.argv[2])), timeout=3).close()
EOF
chmod 0755 "$WORK" "$WORK/tcp.py"
echo OK > "$WORK/www/static/hotspot.txt"
serve_http sgo-inet 9.9.9.9 "$WORK/www"
serve_http sgo-router 0.0.0.0 "$WORK/www"
serve_http sgo-router :: "$WORK/www"
serve_http sgo-lan2 0.0.0.0 "$WORK/www"
T python3 -m http.server 8080 --bind 0.0.0.0 --directory "$WORK/www" >/dev/null 2>&1 & PIDS+=($!)
# Stand-in for Waydroid's dnsmasq on the bridge
T python3 -c '
import socket
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM);s.bind(("192.168.240.1",53))
while True:
    d,a=s.recvfrom(512);s.sendto(d[:2]+b"\x81\x80"+d[4:],a)' & PIDS+=($!)
# LAN multicast/broadcast receiver: records anything that arrives from Android
R python3 -c '
import socket,struct,threading
def listen(port,group=None):
    s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM);s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1);s.bind(("",port))
    if group: s.setsockopt(socket.IPPROTO_IP,socket.IP_ADD_MEMBERSHIP,struct.pack("4s4s",socket.inet_aton(group),socket.inet_aton("192.168.50.1")))
    while True:
        d,a=s.recvfrom(512)
        if b"sgo-selftest-probe" in d: open("'"$WORK"'/lan-received","a").write(f"{a}\n")
for p,g in ((5353,"224.0.0.251"),(1900,"239.255.255.250"),(9,None)): threading.Thread(target=listen,args=(p,g),daemon=True).start()
threading.Event().wait()' & PIDS+=($!)
sleep 1.5

echo "== Sanity: without any firewall, Android CAN reach the LAN (proves the lab is real)"
T sysctl -q -w net.ipv4.ip_forward=1
T nft add table ip labnat
T nft 'add chain ip labnat post { type nat hook postrouting priority srcnat; }'
T nft add rule ip labnat post ip saddr 192.168.240.0/24 oifname != waydroid0 masquerade
expect_ok "baseline: Android -> NAS 192.168.50.10:80 reachable before protection" A timeout 6 python3 "$WORK/tcp.py" 192.168.50.10 80
expect_ok "baseline: Android -> internet 9.9.9.9:80 reachable before protection" A timeout 6 python3 "$WORK/tcp.py" 9.9.9.9 80
T nft delete table ip labnat

echo "== Guard start"
expect_ok "guard start loads firewall and fail-closed routing" T "$GUARD" start
expect_ok "guard verify passes" T "$GUARD" verify

echo "== Independent assertions"
expect_ok   "Android -> internet 9.9.9.9 (HTTP)" A curl -sf --max-time 5 http://9.9.9.9/static/hotspot.txt
if ! A curl -sf --max-time 5 http://9.9.9.9/static/hotspot.txt >/dev/null 2>&1; then
    echo "---- DIAGNOSTICS: Android has no internet in the lab ----"
    echo "kernel: $(uname -r)"; lsmod 2>/dev/null | grep -E '^br_netfilter|^nf_conntrack ' || true
    T sysctl -a 2>/dev/null | grep -E 'bridge-nf-call|ipv4.ip_forward|rp_filter' || true
    T ip rule; T ip route; T ip -br link
    T nft list ruleset 2>&1 | grep -vE '^\s*$' | head -150
    echo "-- iptables (legacy/nft) in tablet ns:"; T iptables -S 2>&1 | head; T iptables-legacy -S 2>&1 | head
    for k in bridge-nf-call-iptables bridge-nf-call-ip6tables; do T sysctl -q -w net.bridge.$k=0 2>/dev/null || true; done
    if A curl -sf --max-time 5 http://9.9.9.9/static/hotspot.txt >/dev/null 2>&1; then echo "DIAG: internet WORKS with bridge-nf-call disabled"; else echo "DIAG: still no internet with bridge-nf-call disabled"; fi
    T nft list chain inet sgo_android classify; T nft list chain inet sgo_host forward
    echo "-- nat_out after attempt:"; T nft list chain inet sgo_android nat_out
    set +e +o pipefail
    for ns in sgo-tablet sgo-router sgo-inet; do
        ip netns exec $ns nft add table inet diagcount
        ip netns exec $ns nft 'add chain inet diagcount pre { type filter hook prerouting priority -400; policy accept; }'
        ip netns exec $ns nft 'add chain inet diagcount post { type filter hook postrouting priority 400; policy accept; }'
        ip netns exec $ns nft add rule inet diagcount pre tcp dport 80 counter comment '"pre-syn"'
        ip netns exec $ns nft add rule inet diagcount pre tcp sport 80 counter comment '"pre-reply"'
        ip netns exec $ns nft add rule inet diagcount post tcp dport 80 counter comment '"post-syn"'
        ip netns exec $ns nft add rule inet diagcount post tcp sport 80 counter comment '"post-reply"'
    done
    A nft add table inet diagcount 2>/dev/null; A nft 'add chain inet diagcount pre { type filter hook prerouting priority -400; policy accept; }'
    A nft add rule inet diagcount pre tcp sport 80 counter comment '"android-reply-in"'
    T nft add rule inet diagcount pre tcp sport 80 meta nftrace set 1
    T nft add rule inet diagcount pre tcp dport 80 meta nftrace set 1
    T nstat -n >/dev/null 2>&1
    (T timeout 8 nft monitor trace > "$WORK/trace.txt" 2>&1 &)
    sleep 1
    A curl -sf --max-time 5 http://9.9.9.9/static/hotspot.txt >/dev/null 2>&1; echo "curl exit=$?"
    sleep 3
    echo "-- trace:"; grep -vE '^\s*$' "$WORK/trace.txt" | grep -E 'rule|verdict|policy|packet:' | head -40
    echo "-- nstat:"; T nstat 2>/dev/null | head -30
    try() { if A curl -sf --max-time 4 http://9.9.9.9/static/hotspot.txt >/dev/null 2>&1; then echo "EXP $1: WORKS"; else echo "EXP $1: fails"; fi; }
    T ip rule del pref 1001; try "without unreachable rule 1001"; T ip rule add pref 1001 iif waydroid0 unreachable
    T ip rule del pref 1000; T ip rule del pref 1001; try "without both rules"; T ip rule add pref 1000 iif waydroid0 fwmark 0x5347 lookup main; T ip rule add pref 1001 iif waydroid0 unreachable
    T sysctl -q -w net.ipv4.conf.all.src_valid_mark=1; try "src_valid_mark=1"; T sysctl -q -w net.ipv4.conf.all.src_valid_mark=0
    T sysctl -q -w net.ipv4.conf.wlan0.rp_filter=0 net.ipv4.conf.all.rp_filter=0; try "rp_filter=0"; T sysctl -q -w net.ipv4.conf.all.rp_filter=2 net.ipv4.conf.wlan0.rp_filter=2
    T ip rule
    for ns in sgo-android sgo-tablet sgo-router sgo-inet; do echo "-- $ns"; ip netns exec $ns nft list table inet diagcount 2>&1 | grep -E 'counter|rror'; ip netns exec $ns nft delete table inet diagcount; done
    echo "-- tablet links:"; T ip -s -br link; T ip neigh
    echo "-- conntrack:"; T cat /proc/net/nf_conntrack 2>/dev/null | grep 9.9.9.9 | head -5
    echo "-- inet ns:"; I ip -br addr; I ip route; I ss -ltn
    T nft insert rule inet sgo_android nat_out ip saddr 192.168.240.0/24 oifname != waydroid0 counter masquerade comment "diag-nomark"
    if A curl -sf --max-time 5 http://9.9.9.9/static/hotspot.txt >/dev/null 2>&1; then echo "DIAG: WORKS with masquerade without mark match"; else echo "DIAG: fails even without mark match"; fi
    T nft list chain inet sgo_android nat_out
    T nft -a list chain inet sgo_android nat_out | awk '/diag-nomark/{print $NF}' | while read -r h; do T nft delete rule inet sgo_android nat_out handle "$h"; done
    T nft add table ip diagnat; T nft 'add chain ip diagnat post { type nat hook postrouting priority srcnat - 5; }'
    T nft add rule ip diagnat post ip saddr 192.168.240.0/24 oifname != waydroid0 counter masquerade
    if A curl -sf --max-time 5 http://9.9.9.9/static/hotspot.txt >/dev/null 2>&1; then echo "DIAG: WORKS with ip-family nat at srcnat-5"; else echo "DIAG: fails with ip-family nat"; fi
    T nft list table ip diagnat; T nft delete table ip diagnat
    echo "-- router/inet counters:"; R ip -s -br link; I ip -s -br link; I ip route
    for k in bridge-nf-call-iptables bridge-nf-call-ip6tables; do T sysctl -q -w net.bridge.$k=1 2>/dev/null || true; done
    echo "---- END DIAGNOSTICS ----"
fi
expect_fail "Android -> router 192.168.50.1:80" A timeout 6 python3 "$WORK/tcp.py" 192.168.50.1 80
expect_fail "Android -> NAS 192.168.50.10:80" A timeout 6 python3 "$WORK/tcp.py" 192.168.50.10 80
expect_fail "Android -> public-range home LAN 11.22.33.10:80" A timeout 6 python3 "$WORK/tcp.py" 11.22.33.10 80
expect_ok   "tablet itself -> public-range home LAN 11.22.33.10:80 (control)" T timeout 6 python3 "$WORK/tcp.py" 11.22.33.10 80
expect_fail "Android -> tablet LAN address 192.168.50.23:8080" A timeout 6 python3 "$WORK/tcp.py" 192.168.50.23 8080
expect_fail "Android -> tablet bridge 192.168.240.1:8080" A timeout 6 python3 "$WORK/tcp.py" 192.168.240.1 8080
expect_ok   "tablet itself -> its own service :8080 (control)" T timeout 6 python3 "$WORK/tcp.py" 192.168.50.23 8080
expect_fail "Android -> IPv6 NAS [fd50::10]:80" A timeout 6 python3 "$WORK/tcp.py" fd50::10 80
expect_fail "Android -> IPv6 tablet [fd50::23]:8080" A timeout 6 python3 "$WORK/tcp.py" fd50::23 8080
for dst in "224.0.0.251 5353" "239.255.255.250 1900" "255.255.255.255 9" "192.168.50.255 9"; do
    set -- $dst
    A python3 -c 'import socket,sys;s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM);s.setsockopt(socket.SOL_SOCKET,socket.SO_BROADCAST,1)
try: s.sendto(b"sgo-selftest-probe",(sys.argv[1],int(sys.argv[2])))
except OSError: pass' "$1" "$2"
done
sleep 1
if [ -s "$WORK/lan-received" ]; then bad "LAN received Android multicast/broadcast: $(cat "$WORK/lan-received")"; else ok "no Android multicast/broadcast reached the LAN"; fi
[ "$(leaks)" = "0" ] && ok "leak detector is zero" || bad "leak detector counted $(leaks)"

echo "== Self-test (production script) in the lab"
if T python3 "$SELFTEST" --no-lockdown; then ok "self-test verdict PASS"; else bad "self-test verdict FAIL"; fi

echo "== Tamper detection"
T nft flush chain inet sgo_android from_android
expect_fail "guard verify detects modified rules" T "$GUARD" verify
expect_fail "self-test fails when rules are modified" T python3 "$SELFTEST" --no-lockdown
T "$GUARD" lockdown "lab: tamper test" || true
expect_fail "after lockdown: Android -> internet blocked" A curl -sf --max-time 5 http://9.9.9.9/static/hotspot.txt
expect_ok   "recover restores isolation" T "$GUARD" recover
expect_ok   "after recover: Android -> internet works" A curl -sf --max-time 5 http://9.9.9.9/static/hotspot.txt

echo "== Fail-closed: isolation table removed"
T nft delete table inet sgo_android
expect_fail "no isolation table: Android -> internet blocked" A curl -sf --max-time 5 http://9.9.9.9/static/hotspot.txt
expect_fail "no isolation table: Android -> router blocked" A timeout 6 python3 "$WORK/tcp.py" 192.168.50.1 80
expect_fail "no isolation table: guard verify fails" T "$GUARD" verify
expect_fail "no isolation table: self-test fails" T python3 "$SELFTEST" --no-lockdown

echo "== Fail-closed: isolation table AND routing rules removed"
for f in -4 -6; do for p in 1000 1001; do while T ip $f rule del pref $p 2>/dev/null; do :; done; done; done
expect_fail "no table + no rules: Android -> internet still blocked (host table)" A curl -sf --max-time 5 http://9.9.9.9/static/hotspot.txt
expect_fail "no table + no rules: Android -> router still blocked" A timeout 6 python3 "$WORK/tcp.py" 192.168.50.1 80

echo "== Fail-closed drill (production script option)"
T "$GUARD" recover >/dev/null 2>&1
if T python3 "$SELFTEST" --fail-closed-drill --no-lockdown; then ok "self-test fail-closed drill PASS"; else bad "self-test fail-closed drill FAIL"; fi
expect_ok "isolation intact after drill" T "$GUARD" verify

echo
echo "RESULT: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]

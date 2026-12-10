# Android network security

**Goal:** Android apps can use the internet but can't reach anything on your local network: router, TV, printer, NAS, other computers, smart-home devices, or the tablet itself. This is enforced **outside Android**, in the tablet's Linux kernel, so no Android app or Android setting can bypass it.

## How it works

Waydroid connects Android to the tablet through a virtual bridge, `waydroid0` (Android is 192.168.240.112, the tablet side is 192.168.240.1). Everything Android sends passes through three independent layers:

1. **Isolation firewall** (`table inet sgo_android` in `/usr/share/sgo/firewall/sgo.nft`):
   - **Classifies every Android packet.** Packets go to private, shared, link-local, multicast or reserved IPv4 ranges (`blocked4`), to **any subnet the tablet is attached to or has a route to, even if it uses public addresses** (`connected4`, kept current by NetworkManager hooks), or are broadcast, multicast or IPv6. Those are denied. Everything else is marked "internet".
   - **Lets Android reach the tablet only for DHCP and DNS** on 192.168.240.1. Everything else to the tablet is dropped, including the tablet's own Wi-Fi address.
   - **Blocks all IPv6 from Android.** Phase 1 gives Android IPv4 internet only.
   - **Leak detector:** if a denied packet ever tried to leave the tablet, it's dropped and counted. The self-test requires this counter to be zero.
2. **Fail-closed routing** (installed by `sgo-android-guard`): traffic from `waydroid0` is routed **only if it carries the "internet" mark**. All other traffic gets "unreachable". If the isolation firewall is missing, nothing is marked, so Android has no network at all.
3. **Host firewall** (`table inet sgo_host`, replacing firewalld):
   - The tablet forwards only marked Android traffic and its replies.
   - It accepts no unsolicited inbound connections.
   - It answers Android only on DHCP and DNS.

**DNS:** Android asks the tablet's resolver (Waydroid's dnsmasq), which forwards to your normal DNS server. That's the one intentional, host-side path. See the limitations below.

## Guard and fail-closed behavior

`sgo-android-guard` (a boot service) loads the rules, records a fingerprint of them, installs the routing rules and syncs the local subnets.

- **Android can't start unless the guard verifies the setup.** The check is added to `waydroid-container.service` as a startup condition.
- **While Android runs**, the guard re-checks every 3 minutes.
- **If anything is missing or changed**, it triggers a **lockdown**:
  1. Routing to Android is cut and the bridge goes down.
  2. Android is stopped.
  3. A warning appears on screen.
- **Recovery:** open **Android network security → Restore protection**, which runs `sgo-android-recover.service`. It reloads the rules from the read-only system image and re-checks them.

**Reverse-path filter.** Fedora turns on the kernel's loose reverse-path filter (`rp_filter=2`) by default. On current kernels, the fail-closed "unreachable" routing rule makes that filter drop Android's internet replies. GitHub's first CI run caught this; the local test kernel did not. The guard and `/usr/lib/sysctl.d/60-sgo-network.conf` therefore set `rp_filter=0`. In loose mode the filter only rejected sources with no route at all, which is almost nothing on a machine with a default route. Packets with Android's own addresses arriving on any other interface are dropped by nftables (`sgo-spoof`). The lab reproduces Fedora's `rp_filter=2` defaults before the guard starts.

## Self-test

`/usr/libexec/sgo/sgo-android-selftest` runs **every time you open Android**, before the Android window is shown. If it fails, Android is stopped and locked down. It probes from *inside Android's network namespace*:

| Check | Kind | How it's proven (not just "ping failed") |
|---|---|---|
| Rules intact (fingerprint + routing rules) | integrity | guard verify |
| DNS on the bridge answers | positive control | Real query gets a reply |
| Internet reachable | positive (information only) | HTTPS to Fedora's connectivity endpoint, response checked |
| Canary listener on the tablet's own LAN address: reachable from the tablet, not from Android | positive + negative | Proves the probe works and the block is real |
| Router/gateway on ports 80/443/22; every local subnet; 10/8, 172.16/12, 192.168/16, 100.64/10, 169.254.169.254 | negative | Connection fails **and** an isolation-firewall counter increased **and** the leak counter is 0 |
| Tablet IPv6 addresses and link-local | negative | Same |
| mDNS 224.0.0.251, SSDP 239.255.255.250, 255.255.255.255, LAN broadcast | negative | Firewall counted the datagram, no leak |
| `--fail-closed-drill` (manual and in CI) | negative | Deletes the isolation table and confirms Android has no internet or router access, then recovers |

## Lab test (automated, runs in CI and was run locally on 2026-12-10)

`tests/netlab/run-isolation-tests.sh` builds a simulated tablet, Android, home router, NAS, a second home LAN that uses *public-range* addresses, and an internet host, all with Linux network namespaces. It then runs the real rules, guard and self-test.

- **Result: 31/31 checks passed** (`docs/evidence/local-test-run-2026-12-10.txt`).
- The lab first proves that **without** protection, Android *can* reach the NAS and the internet, so the later blocks are meaningful.
- **Tamper detection:** flushing a rule chain is detected, and the self-test fails.
- **Fail-closed:** with the isolation table deleted, Android has no internet and no LAN access. With the table **and** the routing rules deleted, the host firewall still blocks everything.
- **Recovery** restores internet access.

## Limitations (be aware)

1. **DNS goes through the tablet** to your normal DNS server, usually the router. Android can make DNS queries, which the router answers, but it can't open any other connection to the router. Firewall rules block LAN addresses even if a DNS name resolves to one (DNS rebinding).
2. **Router's public (WAN) address:** some routers serve their admin page on their *public* IP to clients inside the network. Android could reach that, because it looks like any internet address and the tablet can't know it without an external lookup. **Fix in the router:** turn off "remote management" or "admin on WAN", and use a strong admin password.
3. **Root compromise:** someone with root access on the tablet can remove all layers. Phase 1 has no verified boot. The guard detects changes but can't prevent a determined root attacker.
4. **IPv4 only for Android.** IPv6-only websites won't work in Android apps.
5. **Casting and printing from Android apps won't work**, by design, since they need LAN access. Planned for later as a narrow per-device exception.
6. **Plasma Mobile's built-in Waydroid settings** can start Android without our launcher. The guard check still applies, because the container can't start without verified isolation, but the per-launch self-test only runs through the **Android** app icon.

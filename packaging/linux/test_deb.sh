#!/usr/bin/env bash
# The Debian package on a machine of CI's (systemd, sudo without a password): installed, the service up under its unit's
# limits, the window and nikoctl reach it, requests go through a profile in proxy and in VPN mode and naive's library
# loads, all as the unit lets them; installed over itself, removed with the profiles kept, purged.
#
#   packaging/linux/test_deb.sh PACKAGE.deb CORE        (CORE: the core's own program, sing-box, for a SOCKS server)
#
# It installs a system service and changes the machine: for CI alone. The service runs in a network namespace of its
# own ("desk", 203.0.113.2), so that VPN mode takes the desk's routes and not the runner's.
set -euo pipefail
[ "${CI:-}" = true ] || { echo "for CI alone: it installs the service on this machine" >&2; exit 1; }
deb=$(realpath "$1")
core=$(realpath "$2")
work=$(mktemp -d)
unit=niko-daemon.service

fail() {
  echo "::error::$*"
  sudo systemctl status --no-pager "$unit" || true
  sudo journalctl --no-pager -n 80 -u "$unit" || true
  tail -n 20 "$work"/*.log || true
  exit 1
}
answers() {
  timeout 120 xvfb-run -a niko --check-daemon > "$work/check.out" 2>&1 || { cat "$work/check.out"; fail "the window does not reach the service ($1)"; }
  cat "$work/check.out"
  grep -Eq 'Niko .*, API [0-9]+, store schema [1-9]' "$work/check.out" || fail "no answer of the service ($1)"
}
active() {
  for _ in $(seq 50); do [ -S /run/niko/niko.sock ] && systemctl is-active -q "$unit" && return; sleep 0.2; done
  fail "the service is not up ($1)"
}

# the desk, and on the runner's side a web server that says where a request came from and a SOCKS server
sudo ip netns add desk
sudo ip link add desk-out type veth peer name uplink0 netns desk
sudo ip addr add 203.0.113.1/24 dev desk-out
sudo ip addr add 198.51.100.7/32 dev desk-out
sudo ip link set desk-out up
sudo ip -n desk link set lo up
sudo ip -n desk addr add 203.0.113.2/24 dev uplink0
sudo ip -n desk link set uplink0 up
sudo ip -n desk route add default via 203.0.113.1 dev uplink0
cat > "$work/web.py" << 'EOF'
import http.server
class From(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200); self.end_headers(); self.wfile.write(self.client_address[0].encode())
http.server.ThreadingHTTPServer(("198.51.100.7", 8080), From).serve_forever()
EOF
nohup python3 -I "$work/web.py" > "$work/web.log" 2>&1 &
echo '{"inbounds": [{"type": "socks", "listen": "203.0.113.1", "listen_port": 1080}], "outbounds": [{"type": "direct"}]}' > "$work/socks.json"
nohup "$core" run -c "$work/socks.json" > "$work/socks.log" 2>&1 &
desk() { sudo ip netns exec desk sudo -u "$(id -un)" "$@"; }
seen() { desk curl -sS --max-time 20 "$@" http://198.51.100.7:8080/; }
for _ in $(seq 50); do seen > /dev/null 2>&1 && break; sleep 0.2; done
[ "$(seen)" = 203.0.113.2 ] || fail "the stand: the web server does not see the desk"

sudo install -d /etc/systemd/system/$unit.d
printf '[Service]\nNetworkNamespacePath=/run/netns/desk\n' | sudo tee /etc/systemd/system/$unit.d/desk.conf > /dev/null

echo "--- installed"
sudo apt-get install -y --no-install-recommends "$deb"
active installed
systemctl is-enabled -q "$unit" || fail "the service does not start with the system"
[ "$(sudo stat -c '%U %a' /var/lib/niko)" = "root 700" ] || fail "/var/lib/niko is not root's alone"
[ -z "$(find /usr/lib/niko ! -user root -o -perm /022 ! -type l)" ] || fail "something in /usr/lib/niko is not root's alone to write"
/usr/lib/niko/slipstream-client --help > /dev/null 2>&1 || [ $? -lt 126 ] || fail "slipstream-client does not run"
answers installed
if command -v pkaction > /dev/null; then
  for action in take-over-service set-insecure-mode; do
    pkaction --verbose --action-id "io.niko.daemon.$action" | grep -q 'implicit active: *auth_admin$' || fail "polkit: $action"
  done
fi

echo "--- a request in proxy mode, then in VPN mode"
echo 'socks://203.0.113.1:1080#deb-socks' | nikoctl import - || fail "import"
nikoctl connect deb-socks --mode proxy || fail "connect, proxy mode"
port=$(nikoctl status --json | python3 -I -c 'import json, sys; print(json.load(sys.stdin)["port"])')
from=$(seen --proxy "socks5h://127.0.0.1:$port") || fail "no request through the local proxy"
[ "$from" = 198.51.100.7 ] || fail "proxy mode: the request came from $from, not from the SOCKS server"
nikoctl disconnect
nikoctl connect deb-socks --mode vpn || fail "connect, VPN mode"
from=$(seen) || fail "no request through the TUN"
[ "$from" = 198.51.100.7 ] || fail "VPN mode: the request came from $from, not from the SOCKS server"

echo "--- installed over itself: the connection comes back"
sudo apt-get install -y --reinstall --no-install-recommends "$deb"
active reinstalled
for _ in $(seq 60); do from=$(seen 2> /dev/null || true); [ "$from" = 198.51.100.7 ] && break; sleep 0.5; done
[ "$from" = 198.51.100.7 ] || fail "after the update the request came from '$from'"
nikoctl disconnect

echo "--- naive's library"
echo 'naive+https://user:pass@203.0.113.1:9#deb-naive' | nikoctl import - || fail "import of naive"
nikoctl connect deb-naive --mode proxy || fail "connect with naive: its library does not load"
sudo grep -q /usr/lib/niko/libcronet.so "/proc/$(systemctl show -p MainPID --value $unit)/maps" || fail "nikod runs without libcronet.so"
nikoctl disconnect

echo "--- removed, installed again, purged"
sudo apt-get remove -y niko
! systemctl is-active -q "$unit" || fail "the service outlived the package"
[ ! -e /usr/lib/niko ] || fail "/usr/lib/niko stayed"
sudo test -d /var/lib/niko/users || fail "removal took the profiles"
sudo apt-get install -y --no-install-recommends "$deb"
active "installed again"
nikoctl list | grep -q deb-socks || fail "the profiles are gone after an installation over a removal"
sudo apt-get purge -y niko
! sudo test -e /var/lib/niko || fail "a purge left /var/lib/niko"
! systemctl cat "$unit" > /dev/null 2>&1 || [ -z "$(systemctl show -p FragmentPath --value "$unit")" ] || fail "a purge left the unit"
echo "the package: installed, used, updated, removed, purged"

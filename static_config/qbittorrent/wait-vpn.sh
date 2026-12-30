#!/bin/sh
# Wait for the gluetun tunnel: if qBittorrent starts before it works, it never gets peers and torrents stay at "waiting for metadata"
# Must be owned by root on the host or linuxserver skips it: sudo chown root:root wait-vpn.sh
for i in $(seq 60); do
  curl -sf --max-time 5 -o /dev/null https://1.1.1.1 && exit 0
  sleep 5
done
echo "VPN still down after 5 min, starting qBittorrent anyway"

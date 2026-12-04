#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"

sudo pacman -S --needed --noconfirm zram-generator earlyoom

sudo install -m 644 "$repo/systemd/zram-generator.conf" /etc/systemd/zram-generator.conf
sudo install -d -m 755 /etc/sysctl.d
sudo install -m 644 "$repo/systemd/sysctl.d/99-zenix-memory.conf" /etc/sysctl.d/99-zenix-memory.conf
sudo install -m 644 "$repo/systemd/earlyoom" /etc/default/earlyoom

sudo systemctl daemon-reload
sudo systemctl start systemd-zram-setup@zram0.service
sudo sysctl --system >/dev/null
sudo systemctl enable earlyoom.service
sudo systemctl restart earlyoom.service

echo "zram:"
zramctl
echo
swapon --show
echo
echo "swappiness: $(cat /proc/sys/vm/swappiness)   earlyoom: $(systemctl is-active earlyoom)"

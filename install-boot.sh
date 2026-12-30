#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$(realpath -- "$0")")"
sudo install -Dm644 profile/scripts/ascii-boot.py /usr/local/share/kiroshi/ascii-boot.py
sudo install -Dm644 kiroshi-boot@.service /etc/systemd/system/kiroshi-boot@.service
unit="kiroshi-boot@$(id -u).service"
config=${XDG_CONFIG_HOME:-$HOME/.config}
# Quote substitutions for the unit file and store the same settings path
# even when XDG_CONFIG_HOME is only set in the graphical session.
python3 - "$config" <<'PY' | sudo install -Dm644 /dev/stdin "/etc/systemd/system/$unit.d/config.conf"
import json, sys
print('[Service]')
print('Environment=' + json.dumps('XDG_CONFIG_HOME=' + sys.argv[1].replace('%', '%%'), ensure_ascii=False))
PY
sudo systemctl daemon-reload
sudo systemctl enable "$unit"
echo "Заставка до входа включена со следующей загрузки. Её можно отключить в Life Vision Revelation Control → ASCII."

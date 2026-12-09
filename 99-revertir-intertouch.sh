#!/usr/bin/env bash
# Revierte el cambio a SMBus/RMI4 y deja el touchpad como estaba (PS/2).
# Uso: sudo bash 99-revertir-intertouch.sh
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Hay que ejecutarlo con sudo:  sudo bash $0" >&2
    exit 1
fi

CONF=/etc/modprobe.d/psmouse-synaptics.conf

rm -f "$CONF"
echo "Borrado $CONF"

update-initramfs -u
echo "initramfs regenerado. Reinicia para volver a PS/2."

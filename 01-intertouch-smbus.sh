#!/usr/bin/env bash
# ThinkPad X260 (Synaptics LEN2014): mover el touchpad del bus PS/2 al bus
# SMBus usando RMI4. Es el cambio con mayor impacto: el kernel lo anuncia en
# el log con "Your touchpad ... says it can support a different bus".
#
# Efecto: multitáctil real, sensibilidad a la presión, mejor rechazo de palma,
# seguimiento más suave y base para gestos de 3/4 dedos.
#
# Uso:  sudo bash 01-intertouch-smbus.sh
# Revertir: borrar /etc/modprobe.d/psmouse-synaptics.conf y reiniciar
#           (o ejecutar 99-revertir.sh con sudo).
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Hay que ejecutarlo con sudo:  sudo bash $0" >&2
    exit 1
fi

CONF=/etc/modprobe.d/psmouse-synaptics.conf

echo "[1/4] Escribiendo $CONF"
cat > "$CONF" <<'EOF'
# ThinkPad X260: usar SMBus/RMI4 para el touchpad Synaptics en lugar de PS/2.
# Revertir: borrar este archivo, ejecutar 'sudo update-initramfs -u' y reiniciar.
options psmouse synaptics_intertouch=1
EOF

echo "[2/4] Regenerando initramfs (tarda unos segundos)"
update-initramfs -u

echo "[3/4] Intentando activarlo en caliente (sin reiniciar)"
if modprobe -r psmouse 2>/dev/null; then
    modprobe psmouse synaptics_intertouch=1 2>/dev/null || true
    sleep 2
else
    echo "      psmouse está en uso; no se recarga ahora."
fi

echo "[4/4] Comprobación"
if lsmod | grep -q '^rmi_smbus' || grep -qi 'Synaptics.*RMI4\|rmi4' /proc/bus/input/devices 2>/dev/null; then
    echo "      RMI4/SMBus ACTIVO."
    grep -i -A4 'synaptics\|rmi4' /proc/bus/input/devices 2>/dev/null | grep -E 'Name|Handlers' || true
else
    echo "      Sigue en PS/2; se activará en el próximo arranque."
fi

cat <<'EOF'

Listo. Pasos siguientes:
  1) Si no se activó en caliente: reinicia el equipo.
  2) Tras reiniciar, ejecuta:  bash 02-aplicar-ajustes.sh
     (el touchpad tendrá otro nombre y KDE vuelve a sus valores por defecto)
  3) Verifica:  sudo libinput list-devices | grep -A10 -i synaptics
     Debe aparecer como dispositivo i2c/RMI4, no como "SynPS/2".

Si el touchpad dejara de responder: borra el archivo, update-initramfs -u y reinicia.
El teclado interno sigue funcionando siempre (es otro driver).
EOF

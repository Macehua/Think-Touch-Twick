#!/usr/bin/env bash
# Ajustes óptimos para el touchpad en KDE Plasma 6 (Wayland).
# No requiere root. Idempotente: se puede ejecutar las veces que haga falta,
# por ejemplo después de reiniciar o de cambiar el touchpad de bus (RMI4).
set -uo pipefail

SVC=org.kde.KWin
IFACE=org.kde.KWin.InputDevice

TP=""
for path in $(busctl --user tree "$SVC" 2>/dev/null \
              | grep -o '/org/kde/KWin/InputDevice/event[0-9]*' | sort -u); do
    if [[ "$(busctl --user get-property "$SVC" "$path" "$IFACE" touchpad 2>/dev/null)" == "b true" ]]; then
        TP="$path"
        break
    fi
done

if [[ -z "$TP" ]]; then
    echo "ERROR: KWin no expone ningún touchpad." >&2
    exit 1
fi

name=$(busctl --user get-property "$SVC" "$TP" "$IFACE" name 2>/dev/null | sed 's/^s //; s/^"//; s/"$//')
echo "Touchpad detectado: ${name:-?}  ($TP)"

setb() { busctl --user set-property "$SVC" "$TP" "$IFACE" "$1" b "$2" >/dev/null 2>&1 || echo "  (omitido: $1)"; }
setd() { busctl --user set-property "$SVC" "$TP" "$IFACE" "$1" d "$2" >/dev/null 2>&1 || echo "  (omitido: $1)"; }

# --- Toque y clic ---
setb tapToClick true       # tocar = clic
setb tapAndDrag true       # tocar+arrastrar = mover
setb tapDragLock true      # tras arrastrar, el gesto queda "pegado" hasta soltar

# --- Método de clic ---
# clickfinger: 1 dedo = izq, 2 dedos = der, 3 dedos = medio (en toda la superficie).
# Para volver a "zonas" (clic derecho en la esquina inferior derecha):
#   setb clickMethodClickfinger false ; setb clickMethodAreas true
setb clickMethodClickfinger true
setb clickMethodAreas false

# --- Desplazamiento ---
setb naturalScroll true    # contenido sigue el dedo
setb scrollTwoFinger true  # dos dedos
setb scrollEdge false      # sin scroll de borde (causa saltos accidentales)
setd scrollFactor 1.0

# --- Puntero ---
setd pointerAcceleration 0.0
setb pointerAccelerationProfileAdaptive true
setb pointerAccelerationProfileFlat false

# --- Prevención de toques accidentales ---
setb disableWhileTyping true
# setb disableEventsOnExternalMouse true   # descomentar si usas ratón externo a menudo

# --- Ruido ---
setb middleEmulation false
setb lmrTapButtonMap false
setb leftHanded false

echo
echo "Valores activos ahora:"
for p in tapToClick tapAndDrag tapDragLock clickMethodClickfinger clickMethodAreas \
         naturalScroll scrollTwoFinger scrollEdge scrollFactor pointerAcceleration \
         disableWhileTyping; do
    printf '  %-32s %s\n' "$p" "$(busctl --user get-property "$SVC" "$TP" "$IFACE" "$p" 2>/dev/null)"
done

echo
echo "Persistencia: KWin guarda en ~/.config/kcminputrc lo que difiere del valor"
echo "por defecto. El resto se re-aplica solo al iniciar sesión."

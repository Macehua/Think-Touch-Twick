# ThinkPad X260 — touchpad exprimido en KDE Plasma 6 (Wayland)

Equipo detectado: **Lenovo ThinkPad X260**, Ubuntu 26.04, kernel 7.0, Plasma 6.6.7,
sesión Wayland, touchpad `SynPS/2 Synaptics TouchPad` (PNP `LEN2014`).

## Qué hay aquí

| Archivo | Root | Para qué |
|---|---|---|
| `01-intertouch-smbus.sh` | sí | Pasa el touchpad de PS/2 a SMBus/RMI4 |
| `02-aplicar-ajustes.sh` | no | Afina toque, clic, scroll, aceleración y palma |
| `99-revertir-intertouch.sh` | sí | Deshace el cambio de bus |

## Paso 1 — Cambio de bus (el que más se nota)

El kernel ya avisa en el log de que el touchpad soporta un bus mejor:

```
psmouse serio1: synaptics: Your touchpad (PNP: LEN2014 PNP0f13) says it can
support a different bus. ... you might want to try setting
psmouse.synaptics_intertouch to 1
```

En PS/2 el touchpad va "capado": sin presión real, sin multitáctil completo y con
rechazo de palma pobre. RMI4 por SMBus le da al driver toda la información que el
hardware ya tiene.

```bash
sudo bash 01-intertouch-smbus.sh
```

- Persiste en `/etc/modprobe.d/psmouse-synaptics.conf` y regenera el initramfs.
- Intenta aplicarlo en caliente; si no, se activa al reiniciar.
- **Reinicia** para asegurar.

## Paso 2 — Ajustes finos

```bash
bash 02-aplicar-ajustes.sh
```

Se ejecuta **después** del reinicio, porque al cambiar de bus el touchpad cambia de
nombre y KDE vuelve a sus valores por defecto. El script lo detecta solo, sin
depender del nombre.

Qué deja configurado:

- **Toque = clic**, tocar+arrastrar = mover, y *drag lock* (el arrastre queda
  enganchado hasta que sueltas; cómodo para arrastrar ventanas y seleccionar).
- **Clic por dedos** (clickfinger): 1 dedo = izquierdo, 2 = derecho, 3 = medio,
  en cualquier parte de la superficie. Si prefieres el clic derecho en la esquina,
  cambia a `clickMethodAreas` (el propio script trae el comentario).
- **Scroll de dos dedos**, sin scroll de borde (el de borde provoca saltos).
- **Scroll natural** activado.
- **Aceleración 0 con perfil adaptativo**: precisión sin que el puntero "vuele".
- **Desactivado al escribir** (`disableWhileTyping`).
- Sin emulación de botón medio ni botones invertidos.

KWin guarda en `~/.config/kcminputrc` solo lo que difiere del valor por defecto;
el resto se re-aplica solo al iniciar sesión.

## Verificación

```bash
# Debe salir como dispositivo i2c/RMI4 (nombre tipo "Synaptics TM..." o con
# Handlers que incluyan rmi4_core), no como "SynPS/2"
sudo libinput list-devices | grep -A12 -i synaptics

# Ver los eventos en crudo (dedos, presión, gestos)
sudo libinput debug-events --show-keycodes
```

Con RMI4 activo, `libinput` informa `Pressure: y`, varias ranuras multitáctil y
`Size` coherente; en PS/2 esas capacidades aparecen ausentes o falsas.

## Gestos

En esta instalación (Plasma 6.6.7 de Ubuntu 26.04) **no existe la página de
Gestos** en Preferencias del sistema: no está empaquetado el módulo KCM
correspondiente. El touchpad reporta `gestureSupport=true` y KWin sabe leer
gestos, pero la versión empaquetada no expone configuración de gestos.

Por eso **no instalé `libinput-gestures`**: en Wayland `xdotool` no puede
simular atajos globales (solo funciona sobre ventanas XWayland), compite con
KWin por los mismos eventos y exige meter tu usuario en el grupo `input` (da
acceso de lectura a todos los dispositivos de entrada). El beneficio real está
en el cambio a RMI4 y en los ajustes, no en un daemon de gestos.

Si aun así quieres probarlo más adelante:

```bash
sudo apt install libinput-gestures xdotool
sudo usermod -aG input "$USER"   # y vuelve a iniciar sesión
```

## Si algo sale mal

```bash
sudo bash 99-revertir-intertouch.sh
```

El teclado interno nunca depende de `psmouse`, así que siempre podrás escribir y
recuperar el equipo.

## Ajustes manuales equivalentes

Todo lo del paso 2 está también en `Preferencias del sistema → Dispositivos de
entrada → Touchpad`. Los scripts solo te ahorran hacerlo a mano y sobreviven a
los cambios de nombre del dispositivo.

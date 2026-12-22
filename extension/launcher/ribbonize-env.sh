# Variables that make LibreOffice open with the Ribbonize theme, light or dark following
# the system. Sourced (with ".") by open-libreoffice.sh and, when installed by
# system-hook.sh, by LibreOffice itself as program/ooenv. Must be POSIX sh.

# System preference through the portal (GNOME, KDE and others): 1 = dark, 2 = light.
ribbonize_color_scheme=$(gdbus call --session --dest org.freedesktop.portal.Desktop \
  --object-path /org/freedesktop/portal/desktop \
  --method org.freedesktop.portal.Settings.Read org.freedesktop.appearance color-scheme 2>/dev/null)
if [ -z "$ribbonize_color_scheme" ]; then
  ribbonize_color_scheme=$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null)
fi

ribbonize_variant=
case "$ribbonize_color_scheme" in
  *"uint32 1"* | *prefer-dark*) ribbonize_variant=:dark ;;
esac

# GDK_BACKEND=x11 (XWayland): on native Wayland LibreOffice redraws the hovered active
# tab without its active state, so the tab vanishes or gets a double border.
SAL_USE_VCLPLUGIN=gtk3
GDK_BACKEND=x11
GTK_THEME="Ribbonize$ribbonize_variant"
export SAL_USE_VCLPLUGIN GDK_BACKEND GTK_THEME
unset ribbonize_color_scheme ribbonize_variant

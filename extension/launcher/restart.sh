#!/bin/sh
# Started by the Ribbonize extension to restart LibreOffice: waits for the LibreOffice
# process to end, then opens it again. LibreOffice runs as a single process, so a new
# one started before the old one ends would only open a window in the old one.
# Closing asks about unsaved documents and can be cancelled; if LibreOffice is still
# running after two minutes, this script ends without reopening anything.
# Usage: restart.sh PID COMMAND [ARGUMENT...]
office_pid=$1
shift
checks_left=400
while kill -0 "$office_pid" 2>/dev/null; do
    checks_left=$((checks_left - 1))
    [ "$checks_left" -gt 0 ] || exit 0
    sleep 0.3
done
# Without the variables of the old process: the command decides the look again.
unset SAL_USE_VCLPLUGIN GDK_BACKEND GTK_THEME
exec "$@"

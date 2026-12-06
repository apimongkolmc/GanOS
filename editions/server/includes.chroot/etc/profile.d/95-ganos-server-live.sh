# SPDX-License-Identifier: GPL-3.0-or-later
# Displays Gan-Cinst instructions on GanOS Server Edition Live sessions

case "$-" in
    *i*) ;;
    *) return 0 2>/dev/null || exit 0 ;;
esac

if grep -qw "boot=live" /proc/cmdline 2>/dev/null || [ -d /run/live/medium ]; then
    printf '\033[1;38;5;141m[GanOS Server Live]\033[0m \033[38;5;51mRun \033[1msudo gan-cinst\033[0;38;5;51m to install GanOS 27.0.0 Obsidian Server Edition to disk.\033[0m\n\n'
fi

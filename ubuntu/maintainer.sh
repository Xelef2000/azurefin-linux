#!/bin/sh
set -eu
k=@VERSION@
image=/boot/vmlinuz-$k
export INITRD=Yes
case @PHASE@/$1 in
    preinst/install|preinst/upgrade)
        command -v linux-run-hooks >/dev/null || exit 0 ;;
    postinst/configure)
        depmod "$k"
        change=install
        if [ -n "${2:-}" ]; then change=upgrade; fi
        linux-update-symlinks "$change" "$k" "$image" ;;
    prerm/remove)
        linux-check-removal "$k" ;;
    postrm/remove)
        linux-update-symlinks remove "$k" "$image"
        dir=/usr/lib/modules/$k
        rm -f "$dir"/modules.*.bin "$dir"/modules.alias "$dir"/modules.dep \
            "$dir"/modules.devname "$dir"/modules.softdep "$dir"/modules.symbols "$dir"/modules.weakdep
        rmdir "$dir" 2>/dev/null || true ;;
    *) exit 0 ;;
esac
linux-run-hooks image @PHASE@ "$k" "$image" -- "$@"

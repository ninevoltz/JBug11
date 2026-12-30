#!/bin/bash
# Lazarus/FPC build for the Linux port.
# NOTE: lazbuild caches the merged resource object (jbug11.or); it does NOT
# notice .lfm edits. Remove it every build so form changes take effect.
cd "$(dirname "$0")"
rm -f build/x86_64-linux/jbug11.or
lazbuild --widgetset=qt5 src/jbug11.lpi 2>&1 | grep -E "(Error|Fatal):" | grep -v "lazarus/4.4" | grep -vE "^\s*$" | head -15

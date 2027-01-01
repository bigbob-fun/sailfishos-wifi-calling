#!/bin/sh
# Builds the service package (plain scripts, no compiler): any Linux with rpmbuild, from the top of this repository.
# The package ends up in RPMS/noarch/.
set -e
top="$PWD"
mkdir -p "$top/rpmbuild/SOURCES"
cp service/* dialog/* icon/*.png patch/* "$top/rpmbuild/SOURCES/"
rpmbuild -bb --target noarch --define "_topdir $top/rpmbuild" --define "_rpmdir $top/RPMS" \
    --define "_buildhost localhost" --define "_binary_payload w9.gzdio" rpm/sailfish-wifi-calling.spec

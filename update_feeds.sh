#!/bin/sh
# update_feeds.sh
#
# Feed update for RDS OpenWrt builds. See README.GitLocalFeeds.
#
# Usage:
#     ./update_feeds.sh
#
#   1. Chooses the source of the RDS feed: a local checkout if there is
#      one, otherwise GitHub (feeds.conf.default).
#   2. Updates all feeds and installs all packages.
#   3. Removes the upstream packages listed in BROKEN_PACKAGES.
#   4. Reinstalls the packages listed in RDS_OVERRIDES from the RDS feed.

set -e

# Upstream packages to remove after "install -a", separated by spaces.
# Empty for 25.12.7: the packages removed on 25.12.2 (bsbf-resources,
# bsbf-openwrt-resources, onionshare-cli) cause no errors on this release.
BROKEN_PACKAGES=""

# Packages that the RDS feed overrides, separated by spaces. Add a package
# here when the RDS feed starts carrying its own version of it.
RDS_OVERRIDES=""

# A local checkout of the RDS feed repository, if there is one.
RDS_FEED_LOCAL="${RDS_FEED_LOCAL:-../rds-openwrt-feeds}"

cd "$(dirname "$0")"

if [ -d "$RDS_FEED_LOCAL" ]; then
	rds_dir=$(cd "$RDS_FEED_LOCAL" && pwd)
	sed "s|^src-[a-z-]* rds .*|src-link rds $rds_dir|" \
		feeds.conf.default > feeds.conf
	grep -q "^src-link rds $rds_dir\$" feeds.conf || {
		echo "update_feeds.sh: no rds line in feeds.conf.default" >&2
		exit 1
	}
	echo ">>> RDS feed: local checkout $rds_dir (feeds.conf written)"
elif [ -e feeds.conf ]; then
	echo ">>> RDS feed: using the existing feeds.conf"
else
	echo ">>> RDS feed: GitHub, from feeds.conf.default"
fi

echo ">>> Updating all feeds..."
./scripts/feeds update -a

echo ">>> Installing all packages..."
./scripts/feeds install -a

if [ -n "$BROKEN_PACKAGES" ]; then
	echo ">>> Removing broken upstream packages..."
	./scripts/feeds uninstall $BROKEN_PACKAGES
fi

if [ -n "$RDS_OVERRIDES" ]; then
	echo ">>> Reinstalling RDS feed overrides..."
	./scripts/feeds install -f -p rds $RDS_OVERRIDES
fi

echo ">>> Done."

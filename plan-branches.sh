#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0
# Expand $BRANCH (names, globs or "all", comma separated) against the heads
# that exist in $KERNEL_REPO and print a job matrix. $CODENAME may be a comma
# list in the same order, the last name covers the remaining branches.

set -euo pipefail

heads=$(git ls-remote --heads "$KERNEL_REPO" | sed 's|.*refs/heads/||')
IFS=', ' read -ra patterns <<< "${BRANCH:-android12-5.10-staging}"

picked=
for pattern in "${patterns[@]}"; do
	[ "$pattern" != all ] || pattern='*'
	found=
	while read -r head; do
		# shellcheck disable=SC2053 # the pattern is meant to glob
		if [[ $head == $pattern ]]; then found+=$head$'\n'; fi
	done <<< "$heads"
	if [ -z "$found" ]; then
		echo "::error::no branch matches '$pattern' in $KERNEL_REPO" >&2
		printf 'available branches:\n%s\n' "$heads" >&2
		exit 1
	fi
	picked+=$found
done

printf %s "$picked" | awk '!seen[$0]++' | jq -Rnc --arg codename "$CODENAME" '
	($codename | split(",") | map(gsub("^ +| +$"; ""))) as $names |
	[inputs] | to_entries | map({branch: .value, codename: ($names[.key] // $names[-1])})'

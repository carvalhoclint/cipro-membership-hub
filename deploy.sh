#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
sf config get target-org
sf data query --target-org cipro-dev --query 'SELECT Name, Id, OrganizationType FROM Organization'
read -r -p 'Confirm this is a dedicated empty CIPro Developer Edition org. Type CIPRO to deploy: ' answer
[ "$answer" = CIPRO ] || exit 1
sf project deploy start --source-dir force-app --target-org cipro-dev --test-level RunSpecifiedTests --tests CIProIntakeTest --wait 15
sf apex run --file demo.apex --target-org cipro-dev
sf org open --target-org cipro-dev --path /lightning/o/Lead/list

#!/bin/bash
set -eu
cd "$(dirname "$0")"
command -v sf >/dev/null || { echo 'Salesforce CLI required'; exit 1; }
sf org login web --instance-url https://login.salesforce.com
read -r -p 'Enter the CIPro Salesforce username from the login result: ' username
[[ -n "$username" ]] || exit 1
sf data query --target-org "$username" --query 'SELECT Id, Name, OrganizationType FROM Organization'
read -r -p 'Compare with CIPro Setup > Company Information. Type CIPRO only if the ID matches: ' answer
[[ "$answer" == CIPRO ]] || exit 1
sf alias set "cipro-dev=$username"
sf config set target-org=cipro-dev
sf config get target-org
if command -v code >/dev/null; then code -n .; else open -na 'Visual Studio Code' --args "$PWD"; fi

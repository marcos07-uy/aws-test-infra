#!/usr/bin/env bash
set -euo pipefail

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  echo "Source this script so the variables remain in your current shell:"
  echo "  source scripts/export-db-secrets.sh"
  exit 1
fi

# Copy this file to scripts/export-db-secrets.sh, then edit these values before
# running terraform plan/apply. The real script is ignored by git.
export TF_VAR_db_username="wpadmin"
export TF_VAR_db_password="ChangeMe-LabPassword-12345"

echo "Exported Terraform database variables for this shell session."


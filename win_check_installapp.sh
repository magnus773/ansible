#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 3 ]]; then
  echo "Usage: $0 <ansible_user> <ansible_password> <host_limit> [unused_mssql_password]" >&2
  exit 2
fi

readonly username="$1"
readonly password="$2"
readonly host_limit="$3"

readonly ansible_dir="/data/ansible"
readonly result_dir="/data/ansible/file/check_result"
readonly log_file="${result_dir}/wininstallapp.log"
readonly old_log_file="${result_dir}/old_wininstallapp.log"
readonly csv_file="${result_dir}/win_installapp.csv"

mkdir -p "$result_dir"

if [[ -f "$log_file" ]]; then
  mv -f "$log_file" "$old_log_file"
fi

ansible-playbook "${ansible_dir}/win_installapp.yml" \
  -f 15 \
  -i "${ansible_dir}/hosts" \
  -e "ansible_user=${username} ansible_password=${password}" \
  --limit "$host_limit" | tee "$log_file"

if [[ ! -s "$csv_file" ]]; then
  echo "CSV result was not created or is empty: $csv_file" >&2
  exit 1
fi

cat "$csv_file"

ansible-playbook "${ansible_dir}/linux_accountdeploy.yml" \
  -f 15 \
  -i "${ansible_dir}/hosts" \
  -e "ansible_user=${username} ansible_password=${password} sudopasswd=${password} var_file=win_installapp.csv" \
  --limit ts-svn2

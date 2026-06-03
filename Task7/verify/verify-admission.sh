#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

kubectl apply -f "${ROOT_DIR}/01-create-namespace.yaml"

echo "Checking insecure manifests. They must be rejected."
for manifest in "${ROOT_DIR}"/insecure-manifests/*.yaml; do
  if kubectl apply --dry-run=server -f "${manifest}" >/tmp/verify-admission.out 2>&1; then
    echo "FAIL: ${manifest} was accepted"
    cat /tmp/verify-admission.out
    exit 1
  fi
  echo "OK: ${manifest} was rejected"
done

echo "Checking secure manifests. They must pass validation."
for manifest in "${ROOT_DIR}"/secure-manifests/*.yaml; do
  kubectl apply --dry-run=server -f "${manifest}"
  echo "OK: ${manifest} passed"
done

echo "PodSecurity admission validation completed"


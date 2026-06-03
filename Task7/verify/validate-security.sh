#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

kubectl apply -f "${ROOT_DIR}/01-create-namespace.yaml"
kubectl apply -f "${ROOT_DIR}/gatekeeper/constraint-templates/"

echo "Waiting for Gatekeeper constraint templates to become available"
sleep 10

kubectl apply -f "${ROOT_DIR}/gatekeeper/constraints/"

"${ROOT_DIR}/verify/verify-admission.sh"

echo "Gatekeeper constraints installed:"
kubectl get constraints


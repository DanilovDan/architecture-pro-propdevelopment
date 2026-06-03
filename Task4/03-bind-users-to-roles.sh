#!/usr/bin/env bash
set -euo pipefail

kubectl create clusterrolebinding pd-viewers-view \
  --clusterrole=propdevelopment-cluster-viewer \
  --group=pd-viewers \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl create clusterrolebinding pd-security-audit \
  --clusterrole=propdevelopment-security-auditor \
  --group=pd-security \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl create clusterrolebinding pd-security-secrets \
  --clusterrole=propdevelopment-secret-reader \
  --group=pd-security \
  --dry-run=client -o yaml | kubectl apply -f -

kubectl create clusterrolebinding pd-platform-admins \
  --clusterrole=cluster-admin \
  --group=pd-platform-admins \
  --dry-run=client -o yaml | kubectl apply -f -

for namespace in sales-services tenant-services finance-services data-services; do
  kubectl create rolebinding "pd-operators-${namespace}" \
    --clusterrole=propdevelopment-namespace-operator \
    --group=pd-operators \
    --namespace="${namespace}" \
    --dry-run=client -o yaml | kubectl apply -f -
done

echo "Role bindings created"


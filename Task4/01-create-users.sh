#!/usr/bin/env bash
set -euo pipefail

CERT_DIR="${CERT_DIR:-./certs}"
KUBE_CLUSTER="${KUBE_CLUSTER:-minikube}"

mkdir -p "${CERT_DIR}"

create_user() {
  local user="$1"
  local group="$2"
  local csr_name="${user}-csr"

  openssl genrsa -out "${CERT_DIR}/${user}.key" 2048
  openssl req -new \
    -key "${CERT_DIR}/${user}.key" \
    -out "${CERT_DIR}/${user}.csr" \
    -subj "/CN=${user}/O=${group}"

  kubectl delete csr "${csr_name}" --ignore-not-found=true

  cat <<EOF | kubectl apply -f -
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: ${csr_name}
spec:
  request: $(base64 < "${CERT_DIR}/${user}.csr" | tr -d '\n')
  signerName: kubernetes.io/kube-apiserver-client
  expirationSeconds: 31536000
  usages:
    - client auth
EOF

  kubectl certificate approve "${csr_name}"
  kubectl get csr "${csr_name}" -o jsonpath='{.status.certificate}' | base64 --decode > "${CERT_DIR}/${user}.crt"

  kubectl config set-credentials "${user}" \
    --client-certificate="${CERT_DIR}/${user}.crt" \
    --client-key="${CERT_DIR}/${user}.key" \
    --embed-certs=true

  kubectl config set-context "${user}@${KUBE_CLUSTER}" \
    --cluster="${KUBE_CLUSTER}" \
    --user="${user}" \
    --namespace=tenant-services
}

create_user "business-analyst" "pd-viewers"
create_user "platform-operator" "pd-operators"
create_user "security-auditor" "pd-security"
create_user "platform-admin" "pd-platform-admins"

echo "Users and kubeconfig contexts created in ${CERT_DIR}"

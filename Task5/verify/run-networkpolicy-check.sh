#!/usr/bin/env bash
set -u -o pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MANIFEST="${ROOT_DIR}/Task5/non-admin-api-allow.yaml"
NS="task5-verify-${TASK5_VERIFY_SUFFIX:-$(date +%s)}"
FAILURES=0

cleanup() {
  kubectl delete namespace "${NS}" --wait=false >/dev/null 2>&1 || true
}

section() {
  printf '\n==== %s ====\n' "$1"
}

run_cmd() {
  printf '$ %s\n' "$*"
  "$@"
}

run_wget_case() {
  local source_role="$1"
  local target_service="$2"
  local expected="$3"
  local test_name
  test_name="test-${source_role}-${target_service}-$(date +%s%N | tail -c 6)"
  test_name="${test_name//[^a-zA-Z0-9-]/-}"

  section "${source_role} -> ${target_service} (${expected})"
  printf '$ kubectl run %s --rm -i --restart=Never --image=alpine --pod-running-timeout=60s \\\n' "${test_name}"
  printf '    --labels role=%s -n %s -- wget -qO- --timeout=2 http://%s\n' \
    "${source_role}" "${NS}" "${target_service}"

  local output
  local rc
  output="$(
    kubectl run "${test_name}" \
      --rm -i \
      --restart=Never \
      --image=alpine \
      --pod-running-timeout=60s \
      --labels "role=${source_role}" \
      -n "${NS}" \
      -- wget -qO- --timeout=2 "http://${target_service}" 2>&1
  )"
  rc=$?

  if [[ "${rc}" -eq 0 ]]; then
    printf '%s\n' "${output}" | sed -n '/<h1>/p'
  else
    printf '%s\n' "${output}" | sed -n '/wget:/p;/deleted from/p;/terminated (Error)/p'
  fi
  printf '[exit=%s]\n' "${rc}"

  if [[ "${expected}" == "allow" && "${rc}" -eq 0 ]]; then
    printf 'RESULT: PASS, traffic allowed as expected\n'
    return
  fi

  if [[ "${expected}" == "deny" && "${rc}" -ne 0 ]]; then
    printf 'RESULT: PASS, traffic denied as expected\n'
    return
  fi

  printf 'RESULT: FAIL, expected %s but exit code was %s\n' "${expected}" "${rc}"
  FAILURES=$((FAILURES + 1))
}

trap cleanup EXIT

section "Cluster"
run_cmd kubectl config current-context
run_cmd kubectl version --client --output=yaml

section "Create isolated namespace"
run_cmd kubectl create namespace "${NS}"

section "Create four nginx pod/service pairs"
run_cmd kubectl run front-end-app --image=nginx --labels role=front-end --expose --port 80 -n "${NS}"
run_cmd kubectl run back-end-api-app --image=nginx --labels role=back-end-api --expose --port 80 -n "${NS}"
run_cmd kubectl run admin-front-end-app --image=nginx --labels role=admin-front-end --expose --port 80 -n "${NS}"
run_cmd kubectl run admin-back-end-api-app --image=nginx --labels role=admin-back-end-api --expose --port 80 -n "${NS}"

section "Wait for pods"
run_cmd kubectl wait --for=condition=Ready pod -l role=front-end -n "${NS}" --timeout=120s
run_cmd kubectl wait --for=condition=Ready pod -l role=back-end-api -n "${NS}" --timeout=120s
run_cmd kubectl wait --for=condition=Ready pod -l role=admin-front-end -n "${NS}" --timeout=120s
run_cmd kubectl wait --for=condition=Ready pod -l role=admin-back-end-api -n "${NS}" --timeout=120s

section "Apply NetworkPolicy"
run_cmd kubectl apply -n "${NS}" -f "${MANIFEST}"
run_cmd kubectl get networkpolicy -n "${NS}" -o name

section "Connectivity checks"
run_wget_case "front-end" "back-end-api-app" "allow"
run_wget_case "front-end" "admin-back-end-api-app" "deny"
run_wget_case "admin-front-end" "admin-back-end-api-app" "allow"
run_wget_case "admin-front-end" "back-end-api-app" "deny"
run_wget_case "untrusted-pod" "back-end-api-app" "deny"

section "Summary"
if [[ "${FAILURES}" -eq 0 ]]; then
  printf 'All Task5 NetworkPolicy checks passed.\n'
else
  printf 'Task5 NetworkPolicy checks failed: %s\n' "${FAILURES}"
fi

section "Cleanup"
printf 'Namespace deletion is queued by trap: %s\n' "${NS}"
exit "${FAILURES}"

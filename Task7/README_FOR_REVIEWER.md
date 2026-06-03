# Task7. PodSecurity Admission и OPA Gatekeeper

## Структура

```text
Task7/
├── 01-create-namespace.yaml
├── insecure-manifests/
│   ├── 01-privileged-pod.yaml
│   ├── 02-hostpath-pod.yaml
│   └── 03-root-user-pod.yaml
├── secure-manifests/
│   ├── 01-secure.yaml
│   ├── 02-secure.yaml
│   └── 03-secure.yaml
├── gatekeeper/
│   ├── constraint-templates/
│   │   ├── privileged.yaml
│   │   ├── hostpath.yaml
│   │   └── runasnonroot.yaml
│   └── constraints/
│       ├── privileged.yaml
│       ├── hostpath.yaml
│       └── runasnonroot.yaml
├── verify/
│   ├── verify-admission.sh
│   └── validate-security.sh
├── audit-policy.yaml
└── README_FOR_REVIEWER.md
```

## Что настроено

- Namespace `audit-zone` с PodSecurity Admission `restricted`.
- Три небезопасных pod-манифеста:
  - `privileged: true`;
  - `hostPath`;
  - запуск от root UID 0.
- Три исправленных манифеста с:
  - `runAsNonRoot: true`;
  - `allowPrivilegeEscalation: false`;
  - `capabilities.drop: ["ALL"]`;
  - `readOnlyRootFilesystem: true`;
  - `seccompProfile: RuntimeDefault`;
  - без `hostPath` и `privileged`.
- Gatekeeper constraints:
  - запрет privileged containers;
  - запрет hostPath volumes;
  - обязательные `runAsNonRoot` и `readOnlyRootFilesystem`.

## Проверка PodSecurity Admission

```bash
chmod +x verify/*.sh
kubectl apply -f 01-create-namespace.yaml
./verify/verify-admission.sh
```

Ожидаемый результат:

- файлы из `insecure-manifests/` отклоняются admission controller;
- файлы из `secure-manifests/` проходят server-side dry-run.

## Проверка Gatekeeper

Перед запуском `validate-security.sh` Gatekeeper должен быть установлен в
кластере. После установки:

```bash
./verify/validate-security.sh
```

Скрипт применит ConstraintTemplates, Constraints и выполнит проверку admission.

## Audit policy

`audit-policy.yaml` пишет RequestResponse-события для pod, secrets, RBAC,
NetworkPolicy и Gatekeeper-ресурсов. Этого достаточно, чтобы расследовать:

- попытку создать privileged pod;
- чтение secrets;
- запуск `pods/exec`;
- выдачу `cluster-admin`;
- изменение политик admission/security.


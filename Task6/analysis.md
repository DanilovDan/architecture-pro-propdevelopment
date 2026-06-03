# Отчёт по результатам анализа Kubernetes Audit Log

## Подозрительные события

1. Доступ к секретам:
   - Кто: `system:serviceaccount:secure-ops:monitoring`.
   - Где: `kube-system`, secret `bootstrap-token-cmpnkb`.
   - Код ответа: `403`.
   - Почему подозрительно: сервисный аккаунт мониторинга попытался получить
     системный secret.

2. Привилегированные поды:
   - Кто: `minikube-user`.
   - Где: `secure-ops`, pod `privileged-pod`.
   - Код ответа: `201`.
   - Комментарий: pod создан с `securityContext.privileged=true`.

3. Использование kubectl exec в чужом поде:
   - Кто: `minikube-user`.
   - Где: `kube-system`, pod `coredns-7d764666f9-dbpkv`, subresource `exec`.
   - Код ответа: `101`.
   - Что делал: выполнял `cat /etc/resolv.conf`.

4. Создание RoleBinding с правами cluster-admin:
   - Кто: `minikube-user`.
   - Что создано: `RoleBinding escalate-binding` в `secure-ops`.
   - Кому выдано: `system:serviceaccount:secure-ops:monitoring`.
   - К чему привело: service account `monitoring` получил привязку к
     `ClusterRole cluster-admin`.

5. Удаление audit-policy.yaml:
   - Кто: `admin`.
   - Где: `kube-system`, объект `audit-policy`.
   - Код ответа: `403`.
   - Возможные последствия: попытка отключить или ослабить аудит.

## Что можно считать компрометацией кластера

Компрометация: успешное создание `privileged-pod` и `RoleBinding
escalate-binding` с привязкой service account `monitoring` к `cluster-admin`.

## Какие ошибки допускает политика RBAC

- `minikube-user` может создавать privileged pod.
- `minikube-user` может создавать `RoleBinding` на `ClusterRole cluster-admin`.
- `minikube-user` может выполнять `kubectl exec` в pod namespace `kube-system`.

## Вывод

Нужно ограничить создание privileged workload, создание RoleBinding на
`cluster-admin` и доступ к `pods/exec` в системных namespace.

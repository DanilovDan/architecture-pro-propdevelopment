# Task4. Защита доступа к кластеру Kubernetes

Артефакты задания:

- `roles.md` — таблица ролей, полномочий и групп пользователей.
- `01-create-users.sh` — создание пользователей через client certificates.
- `02-create-roles.sh` — создание namespaces, ClusterRole/Role.
- `03-bind-users-to-roles.sh` — привязка групп пользователей к ролям.

Порядок применения на пустом Minikube:

```bash
chmod +x ./*.sh
./01-create-users.sh
./02-create-roles.sh
./03-bind-users-to-roles.sh
```

Проверка:

```bash
kubectl auth can-i list pods --as=business-analyst --as-group=pd-viewers -n tenant-services
kubectl auth can-i get secrets --as=business-analyst --as-group=pd-viewers -n tenant-services
kubectl auth can-i get secrets --as=security-auditor --as-group=pd-security -n tenant-services
kubectl auth can-i update deployments --as=platform-operator --as-group=pd-operators -n tenant-services
```


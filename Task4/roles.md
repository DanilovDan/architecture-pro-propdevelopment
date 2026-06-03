# Роли Kubernetes для PropDevelopment

| Роль | Права роли | Группы пользователей |
| --- | --- | --- |
| `propdevelopment-cluster-viewer` | `get`, `list`, `watch` для pods, services, deployments, replicasets, statefulsets, daemonsets, jobs, cronjobs, configmaps, events, ingresses, networkpolicies. Не имеет доступа к secrets и exec. | `pd-viewers`: бизнес-аналитики, менеджеры продуктовых и операционных команд, которым нужен просмотр состояния сервисов без изменения кластера. |
| `propdevelopment-namespace-operator` | Управление workloads внутри выделенных namespace: deployments, statefulsets, daemonsets, jobs, cronjobs, services, configmaps, ingresses, networkpolicies, pods/log. Не может читать secrets и менять RBAC. | `pd-operators`: разработчики, инженеры эксплуатации и DevOps продуктовых команд продаж, ЖКУ, финансов и данных. |
| `propdevelopment-security-auditor` | Просмотр RBAC, serviceaccounts, secrets, networkpolicies, pod security labels, logs и events во всех namespace. Не имеет прав на изменение workloads. | `pd-security`: специалист ИБ и назначенные аудиторы безопасности. |
| `propdevelopment-platform-admin` | Полный доступ к кластеру через `cluster-admin` только для аварийных и инфраструктурных работ. Используется как break-glass, требует MFA и записи в журнале доступа. | `pd-platform-admins`: ограниченная группа DevOps lead и специалист ИБ. |

## Привязка к структуре компании

| Namespace | Назначение | Кто работает |
| --- | --- | --- |
| `sales-services` | Витрина продаж, client-mart, client-tour, client-crm, estate-сервисы. | Команды продаж и операторы продаж. |
| `tenant-services` | Витрина собственников, tenant-core, CRM собственников, интеграция умного дома. | Команды ЖКУ, мобильного приложения, менеджеры УК. |
| `finance-services` | Финансовый контур и бухгалтерские сервисы. | Финансовая команда и бухгалтерия. |
| `data-services` | DWH, BI, аналитика и аудит событий. | Дата-команда, BI-аналитики, ИБ. |

## Принципы

- Бизнес-пользователи получают только просмотр и не видят secrets.
- Операторы продуктовых команд управляют workloads только в выделенных namespace.
- Просмотр secrets и RBAC доступен только группе ИБ.
- `cluster-admin` не используется для повседневной работы.


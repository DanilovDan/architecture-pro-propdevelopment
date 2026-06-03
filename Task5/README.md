# Task5. Управление трафиком внутри Kubernetes

Артефакт задания: `non-admin-api-allow.yaml`.

Дополнительные проверочные артефакты лежат в `verify/`:

- `run-networkpolicy-check.sh` — воспроизводимый live-сценарий проверки в Kubernetes.
- `networkpolicy-summary.txt` и `networkpolicy-summary.png` — краткий вывод проверки.
- `networkpolicy-check.txt` и `networkpolicy-check.png` — полный вывод проверки.

Политики рассчитаны на один namespace, где запущены четыре pod/service с
метками:

- `role=front-end`
- `role=back-end-api`
- `role=admin-front-end`
- `role=admin-back-end-api`

Пример запуска сервисов:

```bash
kubectl run front-end-app --image=nginx --labels role=front-end --expose --port 80
kubectl run back-end-api-app --image=nginx --labels role=back-end-api --expose --port 80
kubectl run admin-front-end-app --image=nginx --labels role=admin-front-end --expose --port 80
kubectl run admin-back-end-api-app --image=nginx --labels role=admin-back-end-api --expose --port 80
kubectl apply -f non-admin-api-allow.yaml
```

Разрешённые направления:

- `front-end` <-> `back-end-api`;
- `admin-front-end` <-> `admin-back-end-api`;
- DNS-запросы к `kube-dns`.

Запрещённые направления по default deny:

- `front-end` -> `admin-back-end-api`;
- `admin-front-end` -> `back-end-api`;
- любые обращения к новому/чужому pod без отдельной политики.

## Проверка

Проверка выполняется через `verify/run-networkpolicy-check.sh`. Скрипт создаёт
временный namespace, применяет политики, проверяет разрешённые и запрещённые
направления через `alpine/wget`, после завершения ставит временный namespace на
удаление.

Скрипт нужен только как дополнительное доказательство проверки и не обязателен
для применения основной политики:

```bash
./Task5/verify/run-networkpolicy-check.sh
```

Результаты проверки:

- `verify/networkpolicy-summary.png` — краткий результат;
- `verify/networkpolicy-check.png` — полный вывод проверки.
- `verify/networkpolicy-summary.txt` и `verify/networkpolicy-check.txt`
  — тот же вывод в текстовом виде.

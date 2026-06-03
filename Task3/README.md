# Task3. Внешние интеграции

Артефакты задания:

- `context.drawio` — C4 context diagram для новых функций умного дома.
- `context.png` — изображение C4 context diagram для просмотра без draw.io-плагина.
- `container-updated.drawio` — обновлённая C4 container diagram.
- `container-updated.png` — изображение обновлённой C4 container diagram для просмотра без draw.io-плагина.
- `external-integration-requirements.md` — требования к внешним интеграциям.

Ключевое архитектурное решение: мобильное приложение собственника не должно
ходить напрямую в API партнёра. Весь обмен с платформой умного дома проходит
через внутренний `Smart Home Integration Gateway`, который проверяет права,
согласия, tenant scope, пишет аудит и ограничивает состав передаваемых данных.

## Диаграмма контекста

![C4 context diagram](context.png)

## Диаграмма контейнеров

![C4 container diagram](container-updated.png)

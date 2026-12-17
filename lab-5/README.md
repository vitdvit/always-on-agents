# Lab-5: Демо й Temporal workflow

Оцінювання: **1 бал, потрібна для сертифіката**. [Повне завдання](https://study.fwdays.com/uk/courseware/?lecture=173640&module=51578)

## Що треба зробити

- [x] Відтворити демо
- [x] MAX: реалізувати Temporal workflow або "status in 5 minute"
- [x] Обрати workflow, які підходять під власні завдання

## Матеріали

- <https://github.com/den-vasyliev/abox/tree/feat/temporal-demo>
- <https://github.com/triageagent-dev/alwayson/tree/feat/avatar>
- <https://docs.temporal.io/design-patterns/>

## Демо

Демо курсу розраховане на Claude через Workload Identity Federation. Тут споти працюють на Gemini:
[`spots-gemini.sh`](spots-gemini.sh) дозволяє їм `generativelanguage.googleapis.com` через
[AX Gateway](k8s/agent-gateway.yaml) і додає заглушку ключа.

| Крок | Що сталося | Журнал |
|---|---|---|
| `make demo` | агент сам відкрив issue для `demo-web` | [run-1](demo/run-1.log) |
| «start a root cause analysis (RCA) of demo-web» | `RCAWorkflow` запустив спота, той знайшов `nginx:no-such-tag` приблизно за хвилину | [run-2](demo/run-2.log) |
| `make demo-fix` | Deployment ожив, issue закрився сам | [run-3](demo/run-3-fix.log) |

У run-1 видно дві невдачі: спот без ключа Gemini впав, а чат зупинив годинний ліміт токенів. Обидві виправлено до run-2.

## MAX: «status in 5 minutes»

[`alwayson-schedule-task.patch`](alwayson-schedule-task.patch) додає агенту інструмент `schedule_task` і
`ScheduledTaskWorkflow` з тестами:

1. Задача записується в пам'ять xray і стає workflow в Temporal.
2. Довговічний таймер чекає до моменту за хвилину до строку.
3. Запускається спот і читає **поточний** стан кластера, а не той, що був під час запиту.
4. Не раніше строку звіт іде в кімнату команди й у пам'ять, спот призупиняється.

| Перевірка | Результат |
|---|---|
| [Звіт через 5 хвилин](demo/run-4-schedule.log) | запит о 02:56:06, спот працює з 03:00, звіт описує стан на 03:00 |
| [Агента вбито під час очікування](demo/run-5-restart.log) | задача все одно завершилася |

Обмеження: якщо споту потрібно понад хвилину, звіт запізниться. У першому прогоні це було менш як хвилина.

Образ з обома патчами збирає [`lab-2/build-image.sh`](../lab-2/build-image.sh). Після оновлення чарту alwayson треба знову
запустити `spots-gemini.sh`.

## Які workflow підходять під мої задачі

Основна робота: підтримка інфраструктури, де більшість операцій довгі й потребують людини.

| Шаблон Temporal | Задача |
|---|---|
| Approval | зміни на мережевому обладнанні та в продакшні лише після підтвердження |
| Delayed Start, Updatable Timer | звіти й перевірки на певний час, перенесення вікна робіт |
| Polling External Services | очікування відновлення реплікації, кінця бекапу чи міграції ВМ |
| Saga | багатокрокове оновлення з відкатом попередніх кроків |
| Entity Workflow | один довгий процес на інцидент: розслідування, спостереження, закриття |

Починати варто з Approval: агент сам шукає причину й готує виправлення, а застосовує його людина.

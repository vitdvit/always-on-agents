# Lab-4: abox, AX і AX Studio

Оцінювання: **1 бал, потрібна для сертифіката**. [Повне завдання](https://study.fwdays.com/uk/courseware/?lecture=173640&module=51578)

## Що треба зробити

- [x] Розгорнути abox і полагодити доступ always-on агента до xray та k8s/gh MCP
- [x] Розібратися з AX та AX Studio
- [x] Запустити sample sandbox, дослідити контролери AX
- [x] MAX: керування акторами й планування завдань ("cluster report in 5 min")
- Додатково: codelab Agent Substrate

## Матеріали

- <https://github.com/google/ax>
- <https://github.com/agentexecutor/studio#quick-start>
- <https://github.com/den-vasyliev/abox/tree/feat/ax-studio>
- <https://codelabs.developers.google.com/codelabs/agent-substrate-nutshell>

## Виконано: доступ агента з пісочниці

Агента запущено як актора Substrate (`task.standing: true` у чарті). Усі три MCP підключилися: xray, Kubernetes, GitHub.
Доступ відкриває AX Gateway: дозволено лише чотири напрямки, ключі підставляє шлюз на виході.

[`access/probe.sh`](access/probe.sh) запускає пісочницю з тим самим Gateway і перевіряє його зсередини,
вивід у [`access/result.log`](access/result.log).

| Напрямок | Результат |
|---|---|
| xray MCP | 200, із заглушкою замість токена |
| GitHub API | 200, із заглушкою замість токена |
| Gemini API | 200, із заглушкою замість ключа |
| Kubernetes API | доступний через `tlsPassthrough` |
| `example.com` | з'єднання заблоковано |
| справжні ключі в оточенні | 0 |

Що заважало доступу:

- замість ключів були заглушки, бо `make seed` ставить їх, коли змінних немає;
- GitHub MCP пускав лише до організації `triageagent-dev`, патч у [Lab-2](../lab-2/);
- споти не мали виходу до Gemini, виправлення в [Lab-5](../lab-5/).

## Виконано: MAX, керування акторами й планування

Агент отримав інструмент `schedule_task`. На прохання «cluster status report in 5 minutes» він створює задачу в Temporal,
за хвилину до строку запускає актора, а після звіту призупиняє його. Код і журнали в [Lab-5](../lab-5/).

## Виконано: sample sandbox

Файли: [`ax/simple-task.yaml`](ax/simple-task.yaml), [`ax/run-sample.sh`](ax/run-sample.sh), вивід у
[`ax/sample-sandbox.log`](ax/sample-sandbox.log).

- Образ з офіційного прикладу (`gcr.io/ax-substrate/...`) без входу не завантажується: `DENIED`, задача стає `Crashed`.
  Взято публічний `ghcr.io/google/ax/ax-runner` з нотаток до релізу `v0.4.0-rc.2`.
- Пісочниця працює на gVisor (`Linux actor 4.19.0-gvisor`).
- Файл, записаний до `suspend`, є на місці після `resume`: стан актора зберігається у snapshot.

AX Studio працює на тому ж кластері й показує ці задачі. Запуск: `make studio` (`ax install` в abox не підходить).

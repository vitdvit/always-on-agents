# Lab-4: abox, AX і AX Studio

Оцінювання: **1 бал, потрібна для сертифіката**. [Повне завдання](https://study.fwdays.com/uk/courseware/?lecture=173640&module=51578)

## Що треба зробити

- [ ] Розгорнути abox і полагодити доступ always-on агента до xray та k8s/gh MCP
- [ ] Розібратися з AX та AX Studio
- [x] Запустити sample sandbox, дослідити контролери AX
- [ ] MAX: керування акторами й планування завдань ("cluster report in 5 min")
- [ ] Додатково: codelab Agent Substrate

## Матеріали

- <https://github.com/google/ax>
- <https://github.com/agentexecutor/studio#quick-start>
- <https://github.com/den-vasyliev/abox/tree/feat/ax-studio>
- <https://codelabs.developers.google.com/codelabs/agent-substrate-nutshell>

## Виконано: sample sandbox

Файли: [`ax/simple-task.yaml`](ax/simple-task.yaml), [`ax/run-sample.sh`](ax/run-sample.sh), вивід у
[`ax/sample-sandbox.log`](ax/sample-sandbox.log).

- Образ з офіційного прикладу (`gcr.io/ax-substrate/...`) без входу не завантажується: `DENIED`, задача стає `Crashed`.
  Взято публічний `ghcr.io/google/ax/ax-runner` з нотаток до релізу `v0.4.0-rc.2`.
- Пісочниця працює на gVisor (`Linux actor 4.19.0-gvisor`).
- Файл, записаний до `suspend`, є на місці після `resume`: стан актора зберігається у snapshot.

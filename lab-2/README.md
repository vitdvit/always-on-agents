# Lab-2: Власний always-on агент

Оцінювання: **1 бал, потрібна для сертифіката**. [Повне завдання](https://study.fwdays.com/uk/courseware/?lecture=173640&module=51578)

## Що треба зробити

- [x] Налаштувати середовище й побудувати агента (промпти, скіли) або запустити готовий `alwayson`
- [x] Додати MCP для Kubernetes і GitHub
- [x] Завершити igi-завдання: знайти коректну версію образу substrate atecontroller

## Матеріали

- <https://github.com/triageagent-dev/alwayson>
- <https://github.com/triageagent-dev/alwayson/blob/main/skills/build-always-on-agent/SKILL.md>

## Середовище

abox (гілка `feat/temporal-demo`) на окремій ВМ: KinD, Kubernetes 1.37, alwayson 0.14.5, модель Gemini.
Агент під'єднаний до трьох MCP: xray, Kubernetes (лише читання) і GitHub (лише читання).

| Файл | Навіщо |
|---|---|
| [`k8s/anthropic-placeholder.yaml`](k8s/anthropic-placeholder.yaml) | без цього ConfigMap под не стартує, а доступу до Claude немає |
| [`k8s/gemini-model.yaml`](k8s/gemini-model.yaml) | патч HelmRelease: Gemini, власний образ, ліміти |
| [`alwayson-github-owner.patch`](alwayson-github-owner.patch) | нові прапорці `--github-allow-owner` і `--chat-max-turns` з тестом |
| [`build-image.sh`](build-image.sh) | збірка образу з патчем і завантаження в KinD |

```sh
./build-image.sh
kubectl apply -f k8s/anthropic-placeholder.yaml
kubectl -n alwayson patch helmrelease alwayson --type merge --patch-file k8s/gemini-model.yaml
```

## Igi-завдання

`break.sh` ставить `ate-controller` неіснуючий образ `atecontroller:v1.0.1a`. Контролер сам відкриває issue
за кілька секунд. Питання агенту ставить `ask.py`, виправлення застосовує `fix.sh`.

| Спроба | Результат | Причина |
|---|---|---|
| [1](igi/attempt-1.log) | 429 від Gemini | free tier: 5 запитів на хвилину |
| [2](igi/attempt-2.log) | `v1.0.1`, але з історії ReplicaSet | GitHub не використано |
| [3](igi/attempt-3.log) | GitHub відмовив | дозволено лише організацію `triageagent-dev`, це зашито в коді |
| [4](igi/attempt-4.log) | релізи прочитано, зупинив ліміт агента | типовий хвилинний ліміт токенів |
| [5](igi/attempt-5.log) | **`v1.0.1` з доказами з GitHub** | після патча і `--model-limit` |

Висновок агента: тегу `v1.0.1a` немає, остання стабільна версія `v1.0.1` (2026-11-08), а `v1.1.0-*` є лише
попередніми випусками. Після `fix.sh` Deployment розгорнувся. Агент має доступ лише на читання, тому зміну вносить людина.

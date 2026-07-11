# Task 2. CI/CD и удалённое хранение Terraform State

В рамках задания настроены:

- удалённое хранение Terraform State в Yandex Object Storage;
- изоляция состояния для окружений `dev`, `stage` и `prod`;
- блокировка состояния при параллельных операциях;
- CI/CD-пайплайн на базе GitHub Actions;
- автоматический `terraform plan` для Pull Request;
- ручной `terraform plan` и `terraform apply`;
- аутентификация GitHub Actions в Yandex Cloud через OIDC без постоянного JSON-ключа.

## Архитектура решения

```text
GitHub Pull Request
        │
        ├── terraform fmt
        ├── terraform init
        ├── terraform validate
        └── terraform plan
                    │
                    ▼
             Yandex Cloud API

GitHub workflow_dispatch
        │
        ├── environment: dev / stage / prod
        ├── action: plan / apply
        └── GitHub Environment approval
                    │
                    ▼
             Yandex Cloud API

Terraform State
        │
        ▼
Yandex Object Storage
├── task2/dev/terraform.tfstate
├── task2/stage/terraform.tfstate
└── task2/prod/terraform.tfstate
```

GitHub Actions получает временный IAM-токен Yandex Cloud через OIDC Workload Identity Federation.

Доступ к S3-совместимому Terraform backend выполняется отдельным сервисным аккаунтом через статический S3-ключ, сохранённый в GitHub Actions Secrets.

## Структура проекта

```text
Task2Advanced/
├── README.md
├── backend/
│   ├── dev.s3.tfbackend
│   ├── stage.s3.tfbackend
│   └── prod.s3.tfbackend
├── modules/
│   └── vm/
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
├── envs/
│   ├── dev/
│   │   ├── backend.tf
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   ├── versions.tf
│   │   └── dev.tfvars
│   ├── stage/
│   │   ├── backend.tf
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   ├── versions.tf
│   │   └── stage.tfvars
│   └── prod/
│       ├── backend.tf
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       ├── versions.tf
│       └── prod.tfvars
└── scripts/
    ├── bootstrap-backend.ps1
    └── bootstrap-ci-identity.ps1

.github/
└── workflows/
    └── terraform-task2.yml
```

Workflow находится в корневой директории `.github/workflows`, поскольку только из неё GitHub Actions загружает определения пайплайнов.

## Terraform-модуль

В задании используется переиспользуемый модуль виртуальной машины из Task 1.

Модуль создаёт:

- виртуальную машину;
- загрузочный диск;
- дополнительный подключаемый диск;
- сетевой интерфейс;
- внутренний IP;
- внешний IP при включённом NAT;
- SSH-доступ через публичный ключ.

Параметры окружений передаются через отдельные `.tfvars`-файлы.

## Удалённый backend

Каждое окружение содержит частично настроенный S3 backend:

```hcl
terraform {
  backend "s3" {}
}
```

Конкретные параметры backend передаются во время `terraform init`:

```powershell
terraform init `
  -reconfigure `
  -backend-config="../../backend/dev.s3.tfbackend"
```

Пример конфигурации:

```hcl
bucket = "future-2-0-tfstate-nmusdk2s8r"
key    = "task2/dev/terraform.tfstate"
region = "ru-central1"

endpoints = {
  s3 = "https://storage.yandexcloud.net"
}

skip_region_validation      = true
skip_credentials_validation = true
skip_requesting_account_id  = true
skip_s3_checksum            = true

use_lockfile = true
```

## Изоляция окружений

Все окружения используют один приватный bucket, но разные ключи состояния:

| Окружение | Ключ объекта |
|---|---|
| `dev` | `task2/dev/terraform.tfstate` |
| `stage` | `task2/stage/terraform.tfstate` |
| `prod` | `task2/prod/terraform.tfstate` |

Это предотвращает смешивание ресурсов и Terraform State разных сред.

Для предотвращения одновременного изменения одного состояния используется:

```hcl
use_lockfile = true
```

Во время операции Terraform создаёт объект блокировки с суффиксом `.tflock`.

## Versioning

Для bucket включён Object Storage Versioning.

Versioning позволяет восстановить предыдущую версию Terraform State в случае:

- ошибочного изменения;
- повреждения состояния;
- случайной перезаписи;
- некорректной операции `apply`.

Bucket создаётся до выполнения `terraform init`, поскольку Terraform backend не может хранить собственное состояние в ещё не созданном хранилище.

## Скрипт создания backend

Файл:

```text
scripts/bootstrap-backend.ps1
```

Скрипт выполняет:

1. Создание сервисного аккаунта `tf-state-sa`.
2. Назначение роли `storage.editor`.
3. Создание приватного Object Storage bucket.
4. Включение versioning.
5. Создание статического S3 access key.
6. Установку переменных текущей PowerShell-сессии.

Запуск:

```powershell
.\Task2Advanced\scripts\bootstrap-backend.ps1
```

После запуска устанавливаются:

```text
TF_STATE_BUCKET
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
```

Секретная часть S3-ключа отображается только при создании и не должна сохраняться в Git.

## Разделение сервисных аккаунтов

В решении используются два сервисных аккаунта.

### `tf-state-sa`

Назначение:

- чтение Terraform State;
- запись Terraform State;
- создание и удаление lock-файла;
- доступ к Yandex Object Storage.

Роль:

```text
storage.editor
```

### `tf-ci-sa`

Назначение:

- выполнение `terraform plan`;
- создание и изменение виртуальных машин;
- создание и подключение дисков;
- использование VPC-подсетей;
- выделение публичного IP для `dev` и `stage`.

Роли:

```text
compute.editor
vpc.user
vpc.publicAdmin
```

Разделение аккаунтов уменьшает область доступа каждого компонента.

## OIDC-аутентификация

GitHub Actions не использует постоянный авторизованный JSON-ключ сервисного аккаунта.

Для аутентификации настроена Yandex Cloud Workload Identity Federation:

```text
name:     github-actions-terraform
issuer:   https://token.actions.githubusercontent.com
audience: https://github.com/dmitriyspeliy
```

GitHub Actions получает OIDC JWT, после чего обменивает его на временный IAM-токен Yandex Cloud.

Созданы отдельные federated credentials:

```text
repo:dmitriyspeliy/architecture-future_2_0:pull_request
repo:dmitriyspeliy/architecture-future_2_0:environment:dev
repo:dmitriyspeliy/architecture-future_2_0:environment:stage
repo:dmitriyspeliy/architecture-future_2_0:environment:prod
```

Скрипт настройки:

```text
scripts/bootstrap-ci-identity.ps1
```

Запуск:

```powershell
.\Task2Advanced\scripts\bootstrap-ci-identity.ps1
```

## GitHub Actions Variables

В репозитории должны быть настроены следующие Actions Variables:

```text
YC_SERVICE_ACCOUNT_ID
YC_CLOUD_ID
YC_FOLDER_ID
OIDC_AUDIENCE
```

Пример:

```text
YC_SERVICE_ACCOUNT_ID = <tf-ci-sa-id>
YC_CLOUD_ID           = <cloud-id>
YC_FOLDER_ID          = <folder-id>
OIDC_AUDIENCE         = https://github.com/dmitriyspeliy
```

Эти значения не являются секретами.

## GitHub Actions Secrets

В репозитории должны быть настроены:

```text
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
TF_VAR_SSH_PUBLIC_KEY
```

Назначение:

| Secret | Назначение |
|---|---|
| `AWS_ACCESS_KEY_ID` | ID статического ключа для S3 backend |
| `AWS_SECRET_ACCESS_KEY` | Секрет статического ключа |
| `TF_VAR_SSH_PUBLIC_KEY` | Публичный SSH-ключ для создаваемой ВМ |

Приватный SSH-ключ не используется в CI/CD и не должен передаваться в GitHub.

## GitHub Environments

Настроены окружения:

```text
dev
stage
prod
```

Для `prod` рекомендуется включить:

```text
Required reviewers
```

Job с `environment: prod` не начнёт выполнение до ручного подтверждения.

Такой approval выполняется до получения environment secrets и до запуска `terraform apply`.

## Логика CI/CD-пайплайна

Workflow:

```text
.github/workflows/terraform-task2.yml
```

### Pull Request

При создании или обновлении Pull Request в ветку `dev` запускаются:

```text
terraform fmt -check
terraform init
terraform validate
terraform plan
```

Проверка выполняется отдельно для:

```text
dev
stage
prod
```

Пайплайн использует matrix strategy.

Результат проверки:

```text
Validate dev   — success
Validate stage — success
Validate prod  — success
Plan dev       — success
Plan stage     — success
Plan prod      — success
```

Pull Request из fork-репозитория не получает доступ к secrets, поэтому шаг с инфраструктурным `plan` для внешнего fork пропускается.

### Ручной запуск

Для ручного запуска используется:

```yaml
workflow_dispatch:
```

Пользователь выбирает:

```text
environment: dev | stage | prod
action:      plan | apply
```

При выборе `plan` выполняются:

```text
terraform init
terraform validate
terraform plan -out=tfplan
```

При выборе `apply` дополнительно выполняется:

```text
terraform apply tfplan
```

Применяется именно сохранённый план, а не повторно сформированный набор изменений.

## Параллельные операции

Workflow использует GitHub Actions `concurrency`.

Для каждого окружения создаётся отдельная группа:

```text
terraform-task2-dev
terraform-task2-stage
terraform-task2-prod
```

Два `apply` для одного окружения не смогут выполняться одновременно.

Дополнительно Terraform backend использует `.tflock`.

## Локальный запуск

### Переменные доступа к backend

```powershell
$Env:AWS_ACCESS_KEY_ID = "<access-key-id>"
$Env:AWS_SECRET_ACCESS_KEY = "<secret-access-key>"
```

### Авторизация провайдера Yandex Cloud

```powershell
$Env:YC_TOKEN = $(yc iam create-token)
$Env:YC_CLOUD_ID = $(yc config get cloud-id)
$Env:YC_FOLDER_ID = $(yc config get folder-id)
```

### SSH-ключ

```powershell
$Env:TF_VAR_ssh_public_key = Get-Content `
  "$HOME\.ssh\id_ed25519.pub" `
  -Raw
```

### Запуск `dev`

```powershell
cd Task2Advanced\envs\dev

terraform init `
  -reconfigure `
  -backend-config="..\..\backend\dev.s3.tfbackend"

terraform validate

terraform plan `
  -var-file="dev.tfvars"
```

Создание ресурсов:

```powershell
terraform apply `
  -var-file="dev.tfvars"
```

Удаление ресурсов:

```powershell
terraform destroy `
  -var-file="dev.tfvars"
```

Для `stage` и `prod` используются соответствующие директории и `.tfbackend`-файлы.

## Проверка отсутствия локального State

В директории окружения не должно быть локального файла:

```text
terraform.tfstate
```

Проверка:

```powershell
Get-ChildItem Task2Advanced\envs -Recurse -Force |
  Where-Object {
    $_.Name -like "*.tfstate*"
  }
```

Команда не должна возвращать файлы.

Terraform State хранится только в Object Storage.

## Проверка форматирования

Из корня репозитория:

```powershell
terraform fmt -check -recursive Task2Advanced
```

Проверка Terraform-конфигураций без backend:

```powershell
@("dev", "stage", "prod") | ForEach-Object {
    terraform "-chdir=Task2Advanced/envs/$_" init -backend=false
    terraform "-chdir=Task2Advanced/envs/$_" validate
}
```

## Безопасность

В Git не добавляются:

```text
.terraform/
*.tfstate
*.tfstate.*
*.tfplan
AWS_SECRET_ACCESS_KEY
IAM-токены
приватные SSH-ключи
JSON-ключи сервисных аккаунтов
```

Файлы `.tfbackend` содержат только:

- адрес S3 endpoint;
- bucket;
- ключ объекта;
- параметры совместимости;
- настройки блокировки.

Access key и secret key в `.tfbackend` отсутствуют.

## Результат

Реализован CI/CD-пайплайн, который:

- автоматически проверяет Terraform-код;
- формирует план для трёх окружений;
- использует удалённое состояние;
- изолирует состояния окружений;
- поддерживает блокировку state;
- выполняет `apply` только при ручном запуске;
- поддерживает approval для защищённых окружений;
- использует временный IAM-токен через OIDC;
- не хранит Terraform State и облачные секреты в Git.
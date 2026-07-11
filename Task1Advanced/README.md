# Task 1. Модульная инфраструктура для нескольких сред

В рамках задания реализован переиспользуемый Terraform-модуль для создания виртуальной машины в Yandex Cloud.

Один и тот же модуль используется для трёх окружений:

- `dev`;
- `stage`;
- `prod`.

Параметры окружений не захардкожены внутри модуля и передаются через отдельные `.tfvars`-файлы.

## Структура проекта

```text
Task1Advanced/
├── README.md
├── modules/
│   └── vm/
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
└── envs/
    ├── dev/
    │   ├── main.tf
    │   ├── variables.tf
    │   ├── outputs.tf
    │   ├── versions.tf
    │   ├── dev.tfvars
    │   └── .terraform.lock.hcl
    ├── stage/
    │   ├── main.tf
    │   ├── variables.tf
    │   ├── outputs.tf
    │   ├── versions.tf
    │   ├── stage.tfvars
    │   └── .terraform.lock.hcl
    └── prod/
        ├── main.tf
        ├── variables.tf
        ├── outputs.tf
        ├── versions.tf
        ├── prod.tfvars
        └── .terraform.lock.hcl
```

## Что создаёт модуль

Модуль `modules/vm` создаёт:

- виртуальную машину;
- загрузочный диск;
- дополнительный подключаемый диск;
- сетевой интерфейс в указанной подсети;
- внутренний IP-адрес;
- внешний IP-адрес, если включён NAT;
- SSH-доступ через публичный ключ.

Зона доступности определяется автоматически по переданному `subnet_id`. Это гарантирует, что виртуальная машина и дополнительный диск создаются в той же зоне, что и подсеть.

## Входные параметры модуля

| Параметр | Тип | Обязательный | Значение по умолчанию | Описание |
|---|---|---:|---|---|
| `name` | `string` | да | — | Имя виртуальной машины |
| `cores` | `number` | да | — | Количество процессорных ядер |
| `memory_gb` | `number` | да | — | Объём оперативной памяти в GB |
| `data_disk_size_gb` | `number` | да | — | Размер дополнительного диска в GB |
| `subnet_id` | `string` | да | — | ID существующей подсети |
| `image_id` | `string` | да | — | ID образа загрузочного диска |
| `ssh_public_key` | `string` | да | — | Публичный SSH-ключ |
| `core_fraction` | `number` | нет | `100` | Гарантированная доля CPU |
| `platform_id` | `string` | нет | `standard-v3` | Аппаратная платформа ВМ |
| `boot_disk_size_gb` | `number` | нет | `20` | Размер загрузочного диска |
| `boot_disk_type` | `string` | нет | `network-hdd` | Тип загрузочного диска |
| `data_disk_type` | `string` | нет | `network-hdd` | Тип дополнительного диска |
| `data_disk_device_name` | `string` | нет | `data-disk` | Имя подключаемого устройства |
| `security_group_ids` | `set(string)` | нет | `[]` | Список Security Group |
| `nat` | `bool` | нет | `false` | Выделять ли внешний IP |
| `ssh_user` | `string` | нет | `ubuntu` | Пользователь для SSH |
| `preemptible` | `bool` | нет | `false` | Создавать ли прерываемую ВМ |
| `description` | `string` | нет | `null` | Описание виртуальной машины |
| `labels` | `map(string)` | нет | `{}` | Метки ресурсов |

Полный интерфейс модуля находится в файле:

```text
modules/vm/variables.tf
```

## Выходные параметры

Модуль возвращает:

| Output | Описание |
|---|---|
| `vm_id` | ID виртуальной машины |
| `vm_name` | Имя виртуальной машины |
| `vm_fqdn` | Полное доменное имя ВМ |
| `internal_ip` | Внутренний IP-адрес |
| `external_ip` | Внешний IP-адрес, если включён NAT |
| `boot_disk_id` | ID загрузочного диска |
| `data_disk_id` | ID дополнительного диска |
| `data_disk_name` | Имя дополнительного диска |
| `data_disk_device_name` | Имя устройства дополнительного диска |
| `zone` | Зона доступности |

## Конфигурации окружений

Каждое окружение является отдельной root-конфигурацией Terraform и вызывает один и тот же модуль:

```hcl
module "vm" {
  source = "../../modules/vm"
}
```

Параметры передаются через отдельные файлы:

```text
envs/dev/dev.tfvars
envs/stage/stage.tfvars
envs/prod/prod.tfvars
```

Пример различий между окружениями:

| Окружение | CPU | RAM | Дополнительный диск | NAT | Preemptible |
|---|---:|---:|---:|:---:|:---:|
| `dev` | 2 | 2 GB | 20 GB | да | да |
| `stage` | 2 | 4 GB | 40 GB | да | нет |
| `prod` | 4 | 8 GB | 100 GB | нет | нет |

## Предварительные требования

Для работы необходимы:

- Terraform `>= 1.6`;
- аккаунт Yandex Cloud;
- существующая VPC-подсеть;
- установленный Yandex Cloud CLI;
- публичный SSH-ключ.

Проверить SSH-ключ в PowerShell:

```powershell
Test-Path "$HOME\.ssh\id_ed25519.pub"
```

## Авторизация в Yandex Cloud

Настройка Yandex Cloud CLI:

```powershell
yc init
```

Перед запуском Terraform необходимо установить переменные окружения:

```powershell
$Env:YC_TOKEN = $(yc iam create-token)
$Env:YC_CLOUD_ID = $(yc config get cloud-id)
$Env:YC_FOLDER_ID = $(yc config get folder-id)
```

Токен, приватный SSH-ключ и Terraform state нельзя добавлять в Git.

## Подготовка `.tfvars`

Перед запуском необходимо указать реальные значения:

```hcl
image_id  = "<image-id>"
subnet_id = "<subnet-id>"

ssh_public_key_path = "~/.ssh/id_ed25519.pub"
```

Получить список подсетей:

```powershell
yc vpc subnet list
```

Получить актуальный образ Ubuntu:

```powershell
yc compute image get-latest-from-family ubuntu-2204-lts `
  --folder-id standard-images
```

## Запуск окружения dev

Из директории `Task1Advanced`:

```powershell
cd envs/dev

terraform init
terraform validate
terraform plan -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
```

После завершения:

```powershell
terraform output
```

Удаление ресурсов:

```powershell
terraform destroy -var-file="dev.tfvars"
```

## Запуск окружения stage

```powershell
cd envs/stage

terraform init
terraform validate
terraform plan -var-file="stage.tfvars"
terraform apply -var-file="stage.tfvars"
```

Удаление ресурсов:

```powershell
terraform destroy -var-file="stage.tfvars"
```

## Запуск окружения prod

```powershell
cd envs/prod

terraform init
terraform validate
terraform plan -var-file="prod.tfvars"
terraform apply -var-file="prod.tfvars"
```

Удаление ресурсов:

```powershell
terraform destroy -var-file="prod.tfvars"
```

## Проверка конфигурации

Из корня репозитория:

```powershell
terraform fmt -check -recursive Task1Advanced
```

Проверка всех окружений:

```powershell
@("dev", "stage", "prod") | ForEach-Object {
    terraform "-chdir=Task1Advanced/envs/$_" validate

    if ($LASTEXITCODE -ne 0) {
        throw "Validation failed for $_"
    }
}
```

## Результат проверки

Конфигурация `dev` была проверена реальным запуском:

- виртуальная машина успешно создана;
- загрузочный диск создан;
- дополнительный диск создан и подключён;
- внутренний и внешний IP-адреса получены;
- SSH-подключение к ВМ выполнено успешно;
- после проверки все ресурсы удалены через `terraform destroy`.

## Безопасность

В Git не добавляются:

```text
.terraform/
*.tfstate
*.tfstate.*
*.tfplan
приватные SSH-ключи
токены Yandex Cloud
```

Файл `.terraform.lock.hcl` сохраняется в репозитории для фиксации версии провайдера.
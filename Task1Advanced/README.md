# Task 1. Reusable Terraform VM module

Переиспользуемый Terraform-модуль для создания виртуальной машины в Yandex Cloud.

Модуль поддерживает разные конфигурации для окружений:

- `dev`
- `stage`
- `prod`

## Структура

```text
Task1Advanced/
├── modules/
│   └── vm/
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
└── envs/
    ├── dev/
    ├── stage/
    └── prod/
# Task 3. Целевая архитектура и управление рисками

В рамках задания спроектирована целевая архитектура компании «Будущее 2.0» на горизонте трёх лет и подготовлен план управления рисками трансформации.

Решение описывает:

- переход от централизованного DWH и ESB к доменной событийной архитектуре;
- подключение новых бизнес-направлений и источников данных;
- создание облачной аналитической платформы и портала самообслуживания;
- изоляцию медицинских и финансовых данных;
- поэтапный отказ от SQL Server 2008, PowerBuilder и Apache Camel;
- архитектурные, технологические и организационные риски;
- конкретные технические и управленческие меры снижения рисков.

## Структура

```text
Task3Advanced/
├── README.md
├── architecture/
│   ├── workspace.dsl
│   └── target-architecture.md
├── diagrams/
│   ├── 01-target-containers.svg
│   ├── 02-data-platform-components.svg
│   ├── 03-portal-components.svg
│   └── generated/
└── risks/
    ├── risk-map.md
    └── risk-management-plan.md
```

## Архитектурные материалы

### Текстовое описание архитектуры

Файл:

```text
architecture/target-architecture.md
```

Документ содержит:

- анализ текущего состояния;
- целевые архитектурные принципы;
- доменные границы;
- описание контейнеров;
- основные потоки данных;
- безопасность и региональное масштабирование;
- этапы миграции;
- критерии вывода legacy-систем;
- технологические решения и компромиссы.

### Исходная C4-модель

Файл:

```text
architecture/workspace.dsl
```

Диаграммы описаны с помощью Structurizr DSL.

Модель содержит три представления:

```text
TargetContainers
DataPlatformComponents
PortalComponents
```

## C4-диаграммы

### 1. Целевая архитектура на уровне контейнеров

![Целевая контейнерная архитектура](diagrams/01-target-containers.svg)

Диаграмма показывает:

- пользователей и внешние системы;
- доменные сервисы;
- API Gateway и Identity Provider;
- событийную платформу;
- Schema Registry;
- B2B Integration Layer;
- Legacy Compatibility Layer;
- платформу данных;
- Lakehouse;
- Query Engine и Semantic Layer;
- портал самообслуживания;
- Power BI;
- observability и security-контур.

Legacy-компоненты используются только как временные мосты совместимости.

### 2. Платформа данных на уровне компонентов

![Компоненты платформы данных](diagrams/02-data-platform-components.svg)

Диаграмма показывает внутреннее устройство контейнера обработки данных:

- Ingestion API;
- CDC Ingestion Adapter;
- Domain Event Consumer;
- Contract Validator;
- Data Policy Enforcement;
- Stream Processor;
- Batch Orchestrator;
- Transformation Engine;
- Data Quality Engine;
- Lakehouse Writer;
- Metadata Publisher;
- Audit Event Emitter.

### 3. Портал самообслуживания на уровне компонентов

![Компоненты портала самообслуживания](diagrams/03-portal-components.svg)

Диаграмма показывает:

- Portal Web UI;
- Authentication Adapter;
- Catalog Search;
- Access Request Workflow;
- Report Designer;
- Query Facade;
- Saved Report Repository;
- Controlled Export Service;
- Portal Audit Client.

## Ключевые архитектурные решения

### Доменное владение

Каждый домен владеет:

- операционной моделью;
- базой данных;
- API;
- событиями;
- аналитическими дата-продуктами;
- качеством данных;
- документацией и SLA.

Прямой доступ одного домена к базе данных другого запрещён.

### Событийная интеграция

Междоменные факты распространяются через события.

Примеры:

```text
PatientRegistered
AppointmentScheduled
InvoiceIssued
PaymentReceived
CreditApproved
DeviceMeasurementReceived
AiDiagnosisCompleted
InventoryUpdated
```

Для надёжной публикации используется Transactional Outbox.

Consumers должны поддерживать идемпотентность, retry, DLQ и контролируемый replay.

### Платформа данных

Целевая аналитическая платформа основана на:

```text
Object Storage
Apache Iceberg
Parquet
Stream Processing
Batch Processing
Data Catalog
Query Engine
Semantic Layer
```

Данные разделяются на зоны:

```text
Raw
Validated
Curated
Data Products
```

### Портал самообслуживания

Портал позволяет:

- искать доступные дата-продукты;
- просматривать описание и качество данных;
- запрашивать доступ;
- выбирать метрики и измерения;
- конструировать отчёты;
- сохранять пользовательские представления;
- выполнять контролируемый экспорт.

### Ограничение медицинских данных

В портал и общий аналитический контур не передаются:

- медицинские карты;
- истории болезни;
- результаты диагностических исследований;
- медицинские изображения.

Clinical Domain остаётся отдельным защищённым контуром.

В корпоративную аналитику могут передаваться только разрешённые обезличенные показатели и агрегаты.

## Домены

В целевой архитектуре выделены:

| Домен | Ответственность |
|---|---|
| Customer & Consent | Профиль клиента, идентификаторы, контакты и согласия |
| Patient Flow | Запись, расписания, посещения и очереди |
| Clinical | Медицинские карты, исследования и клинические данные |
| Clinical Finance | Счета клиник, оплаты и взаиморасчёты |
| Banking & Fintech | Банковские продукты, кредиты, счета и платежи |
| AI & ML | AI-модели, inference и контроль качества моделей |
| Pharmacy Partner | Препараты, остатки, заказы и поставки |
| Medical Device | Телеметрия и обслуживание оборудования |
| Corporate Resources | Персонал, инвентаризация, закупки и ресурсы |

## Масштабирование

Для географического расширения используется региональная cell-based architecture.

Каждая региональная ячейка содержит:

- доменные сервисы;
- операционные базы данных;
- сегмент событийной платформы;
- региональное аналитическое хранилище;
- отдельные ключи шифрования;
- региональные политики доступа.

Между регионами передаются только разрешённые агрегаты, обезличенные данные и технические метрики.

## Отказ от legacy

### Этап 1: 0–6 месяцев

- инвентаризация логики DWH;
- пилотные домены;
- Kafka и Schema Registry;
- DLQ;
- CDC;
- каталог данных;
- Anti-Corruption Layer;
- первый дата-продукт.

### Этап 2: 6–18 месяцев

- перенос критичных доменов;
- извлечение бизнес-логики из DWH;
- перевод Camel-интеграций на события;
- потоковые витрины;
- Semantic Layer;
- подключение фармацевтических партнёров;
- подключение медицинского оборудования.

### Этап 3: 18–36 месяцев

- отключение PowerBuilder;
- прекращение новых интеграций через Camel;
- вывод DWH из роли центральной операционной системы;
- региональное масштабирование;
- удаление временных migration adapters;
- окончательный переход на доменные дата-продукты.

## Карта рисков

Файл:

```text
risks/risk-map.md
```

Карта содержит 18 рисков:

- архитектурные;
- технологические;
- связанные с данными;
- информационная безопасность;
- организационные;
- миграционные;
- финансовые;
- эксплуатационные.

Для каждого риска указаны:

- вероятность;
- влияние на бизнес;
- приоритет;
- возможные последствия.

Критическими определены:

```text
R1  — скрытая бизнес-логика в DWH
R6  — низкое качество legacy-данных
R9  — отсутствие доменного владения
R17 — расхождение данных при параллельной эксплуатации
```

## План управления рисками

Файл:

```text
risks/risk-management-plan.md
```

Документ содержит:

- владельцев рисков;
- предупреждающие меры;
- индикаторы раннего предупреждения;
- планы реагирования;
- контрольные процедуры;
- метрики программы;
- критерии допуска к промышленной эксплуатации.

Меры разделены на технические и управленческие.

### Примеры технических мер

- Transactional Outbox;
- идемпотентные consumers;
- Schema Registry;
- contract tests;
- Data Quality Framework;
- RBAC и ABAC;
- row-level и column-level security;
- distributed tracing;
- Data Lineage;
- Multi-AZ;
- disaster recovery;
- автоматизированная reconciliation.

### Примеры управленческих мер

- назначение Domain Owner;
- назначение Data Product Owner;
- Data Governance Board;
- legacy freeze policy;
- обучение команд;
- архитектурные review;
- бизнес-приёмка миграции;
- Steering Committee;
- FinOps-review;
- compliance review.

## Генерация диаграмм

Для проверки и экспорта используется Structurizr.

### Проверка DSL

```powershell
$task3Path = (Resolve-Path "Task3Advanced").Path

docker run --rm `
  --mount "type=bind,source=$task3Path,target=/workspace" `
  structurizr/structurizr:latest `
  export `
  -workspace /workspace/architecture/workspace.dsl `
  -format json `
  -output /workspace/diagrams/generated
```

### Экспорт Mermaid

```powershell
docker run --rm `
  --mount "type=bind,source=$task3Path,target=/workspace" `
  structurizr/structurizr:latest `
  export `
  -workspace /workspace/architecture/workspace.dsl `
  -format mermaid `
  -output /workspace/diagrams/generated
```

### Преобразование в SVG

```powershell
Get-ChildItem Task3Advanced\diagrams\generated\*.mmd |
  ForEach-Object {
      $output = [System.IO.Path]::ChangeExtension($_.FullName, ".svg")

      npx --yes @mermaid-js/mermaid-cli `
          -i $_.FullName `
          -o $output `
          -b transparent

      if ($LASTEXITCODE -ne 0) {
          throw "Failed to render $($_.Name)"
      }
  }
```

## Проверка результата

Проверить наличие итоговых диаграмм:

```powershell
Get-ChildItem Task3Advanced\diagrams -File |
  Select-Object Name, Length
```

Ожидаемый результат:

```text
01-target-containers.svg
02-data-platform-components.svg
03-portal-components.svg
```

Проверить форматирование и состояние Git:

```powershell
git diff --check
git status --short
```

## Результат

Подготовлено архитектурное решение, которое:

- поддерживает независимое развитие доменов;
- позволяет подключать новые источники данных;
- обеспечивает batch- и near-real-time-аналитику;
- изолирует медицинские и финансовые данные;
- поддерживает выход в новые регионы;
- исключает дальнейшее развитие интеграций через DWH и Camel;
- обеспечивает поэтапный вывод legacy-систем;
- содержит технический и управленческий план снижения рисков.
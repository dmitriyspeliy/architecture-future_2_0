# Task 4. Моделирование домена и событийных интеграций

В рамках задания система «Будущее 2.0» разделена на bounded contexts с применением Domain-Driven Design.

Для каждого контекста определены:

- зона ответственности;
- источник истины;
- ключевые агрегаты;
- бизнес-инварианты;
- публикуемые события;
- подписчики событий;
- тип взаимодействия с другими контекстами.

Также подготовлена целевая событийная модель, показывающая переход от централизованных интеграций через Apache Camel и SQL Server DWH к взаимодействию через доменные события.

## Структура артефактов

```text
Task4Advanced/
├── README.md
├── bounded-contexts.md
├── event-storming.md
├── aggregates.md
├── events.md
└── justification.md
```

## Артефакты

### Bounded contexts

Файл:

```text
bounded-contexts.md
```

Содержит:

- карту bounded contexts;
- классификацию поддоменов;
- ответственность каждого контекста;
- источник истины;
- ключевые понятия;
- публикуемые события;
- основных потребителей;
- Context Map;
- правила взаимодействия между контекстами;
- ограничения на распространение медицинских данных.

Выделены следующие bounded contexts:

| Bounded context | Основная ответственность |
|---|---|
| Customer & Consent | Клиентский профиль, идентификаторы и согласия |
| Patient Flow | Расписание, запись, очередь и посещение |
| Clinical | Клинический приём, диагнозы, назначения и лечение |
| Clinical Finance | Счета за медицинские услуги и взаиморасчёты |
| Banking & Fintech | Платежи, счета, кредитные заявки и договоры |
| AI Diagnostics | Выполнение и контроль AI-исследований |
| Pharmacy | Препараты, остатки, резервирование и выдача |
| Medical Devices | Медицинское оборудование, измерения и обслуживание |
| Corporate Resources | Сотрудники, квалификации, закупки и ресурсы |
| Analytical Data Products | Аналитические модели, метрики и дата-продукты |

## Агрегаты

Файл:

```text
aggregates.md
```

Для агрегатов описаны:

- корень агрегата;
- идентификатор;
- внутренние сущности;
- value objects;
- команды;
- бизнес-инварианты;
- публикуемые доменные события;
- границы транзакционной согласованности.

Примеры агрегатов:

```text
Customer
Consent
Appointment
Visit
ClinicalEncounter
Prescription
DiagnosticOrder
MedicalInvoice
Payment
CreditApplication
CreditAgreement
AIStudy
MedicationReservation
PharmacyOrder
MedicalDevice
MaintenanceRequest
DataProduct
```

Строгая согласованность обеспечивается внутри одного агрегата.

Между bounded contexts используется eventual consistency, доменные события и process managers.

## Каталог событий

Файл:

```text
events.md
```

Каталог содержит:

- название события;
- bounded context — источник;
- агрегат-источник;
- бизнес-семантику;
- основных подписчиков;
- минимальный payload;
- требования к безопасности;
- правила версионирования;
- правила идемпотентной обработки.

Примеры событий:

```text
CustomerRegistered
ConsentGranted
ConsentRevoked
AppointmentScheduled
VisitStarted
VisitCompleted
MedicalServiceProvided
DiagnosticStudyRequested
MedicationPrescribed
InvoiceIssued
PaymentRequested
PaymentCompleted
CreditApplicationApproved
CreditAgreementCreated
AIStudyCompleted
MedicationReserved
MedicationDispensed
DeviceMeasurementReceived
DeviceFaultDetected
DataProductPublished
```

Все события используют общий envelope:

```text
eventId
eventType
eventVersion
occurredAt
producer
aggregateType
aggregateId
aggregateVersion
correlationId
causationId
regionId
tenantId
traceId
payload
```

Основным partition key является `aggregateId`, если контрактом конкретного потока не определён другой стабильный бизнес-ключ.

## Event Storming

Файл:

```text
event-storming.md
```

Документ содержит общую событийную схему и отдельные бизнес-процессы:

1. регистрация и посещение пациента;
2. выполнение AI-исследования;
3. оплата медицинской услуги;
4. назначение и выдача препарата;
5. оформление кредитного договора;
6. получение данных от медицинского оборудования;
7. построение аналитических проекций.

На схемах используются:

```text
Actor
→ Command
→ Aggregate
→ Domain Event
→ Policy / Process Manager
→ следующий Aggregate
```

Для длительных междоменных процессов предусмотрены process managers:

- Medical Payment Process Manager;
- AI Study Process Manager;
- Medication Fulfilment Process Manager;
- Credit Agreement Process Manager.

## Источники и подписчики событий

Примеры взаимодействия:

| Событие | Источник | Подписчики |
|---|---|---|
| `AppointmentScheduled` | Patient Flow | Clinical, Corporate Resources, Analytics |
| `VisitCompleted` | Patient Flow | Clinical Finance, Analytics |
| `MedicalServiceProvided` | Clinical | Clinical Finance |
| `DiagnosticStudyRequested` | Clinical | AI Diagnostics, Medical Devices |
| `MedicationPrescribed` | Clinical | Pharmacy |
| `PaymentRequested` | Clinical Finance | Banking & Fintech |
| `PaymentCompleted` | Banking & Fintech | Clinical Finance, Analytics |
| `CreditApplicationApproved` | Banking & Fintech | Credit Agreement Process Manager |
| `AIStudyCompleted` | AI Diagnostics | Clinical, Analytics |
| `MedicationDispensed` | Pharmacy | Clinical, Analytics |
| `DeviceMeasurementReceived` | Medical Devices | Clinical, Analytics |
| `DataProductPublished` | Analytical Data Products | Self-Service Portal, Power BI |

## Надёжность интеграций

Для публикации и обработки событий предусмотрены:

- Transactional Outbox;
- доставка `at-least-once`;
- идемпотентные consumers;
- уникальный `eventId`;
- business idempotency key;
- Schema Registry;
- contract tests;
- retry topics;
- Dead Letter Queue;
- контролируемый replay;
- optimistic locking;
- `correlationId`, `causationId` и `traceId`.

Изменение агрегата и запись события в Outbox выполняются в одной локальной транзакции:

```text
BEGIN TRANSACTION

UPDATE aggregate
INSERT INTO outbox

COMMIT
```

Распределённые транзакции между bounded contexts не используются.

## Безопасность данных

Clinical является изолированным bounded context.

В общий аналитический контур не передаются:

- медицинские карты;
- истории болезни;
- диагнозы;
- текст клинических заключений;
- результаты анализов;
- диагностические изображения;
- необезличенные результаты AI-исследований.

В аналитику могут поступать только разрешённые обезличенные показатели:

```text
количество посещений;
средняя длительность приёма;
загрузка отделений;
число выполненных исследований;
технические показатели AI-моделей;
статистика использования оборудования.
```

Также в публичные события не включаются:

- паспортные данные;
- номера банковских карт;
- CVV;
- токены;
- приватные ключи;
- секреты внешних систем.

Применяется принцип:

```text
deny by default
```

## Обоснование событийного подхода

Файл:

```text
justification.md
```

Документ сравнивает два варианта интеграции.

### Текущий подход

```text
Операционная система
→ Apache Camel
→ преобразование
→ SQL Server DWH
→ процедура или таблица
→ другая система
```

Основные недостатки:

- централизованная интеграционная логика;
- сильная связанность через общую модель данных;
- DWH участвует в операционных процессах;
- источник истины не всегда очевиден;
- сложно независимо масштабировать направления;
- подключение нового источника требует изменения центральных компонентов;
- бизнес-смысл скрыт внутри SQL и маршрутов Camel.

### Целевой подход

```text
Bounded Context
→ Domain Event
→ Event Platform
→ независимые subscribers
```

Основные преимущества:

- явный владелец каждого события;
- независимое развитие доменов;
- слабая связанность producer и consumers;
- независимое масштабирование потоков;
- near-real-time обработка;
- возможность replay;
- постепенный вывод legacy;
- подключение новых consumers без изменения producer;
- формирование аналитики напрямую из разрешённых событий.

## Роль Kafka

Kafka используется как:

- транспорт событий;
- журнал опубликованных фактов;
- средство независимого масштабирования consumers;
- источник для потоковых аналитических проекций.

Kafka не должна содержать:

- централизованные бизнес-правила;
- общую корпоративную модель данных;
- бизнес-логику внутри Kafka Connect;
- глобальную оркестрацию всех процессов;
- универсальные топики для несвязанных доменов.

Бизнес-семантика остаётся внутри bounded contexts.

## Роль DWH и Camel во время миграции

Переход выполняется постепенно.

На промежуточном этапе допускается схема:

```text
Legacy
→ CDC / Compatibility Layer
→ Integration Event
→ новые consumers
```

После переноса источника истины:

```text
Domain Service
→ Transactional Outbox
→ Domain Event
```

После переключения всех consumers соответствующие маршруты Camel, процедуры DWH и временные адаптеры удаляются.

Новые интеграции через Camel и DWH не создаются.

## Ожидаемый результат

Целевая доменная и событийная архитектура позволяет:

- разделить медицинское, финансовое, аптечное и AI-направления;
- закрепить владельцев данных и событий;
- исключить прямой доступ к базам других доменов;
- подключать новые источники через Anti-Corruption Layer;
- масштабировать домены независимо;
- быстрее обновлять аналитические данные;
- ограничить распространение чувствительной информации;
- поэтапно отказаться от PowerBuilder, Camel и операционной роли DWH.

## Итог

Задание содержит:

- схему bounded contexts;
- Context Map;
- описание агрегатов и инвариантов;
- каталог доменных событий;
- источники и подписчиков событий;
- Event Storming-схемы;
- policies и process managers;
- аргументацию перехода от Camel и DWH к событийной архитектуре.
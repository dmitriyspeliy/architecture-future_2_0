# Bounded Contexts системы «Будущее 2.0»

## 1. Назначение

Документ описывает декомпозицию системы «Будущее 2.0» на bounded contexts с использованием подхода Domain-Driven Design.

Каждый bounded context:

- имеет собственную доменную модель;
- владеет своими агрегатами и данными;
- предоставляет API и публикует доменные события;
- не предоставляет другим контекстам прямой доступ к своей базе данных;
- самостоятельно определяет внутреннее представление сущностей;
- взаимодействует с другими контекстами через события или явно определённые API.

Инфраструктурные компоненты Kafka, Schema Registry, API Gateway, Lakehouse и Data Catalog не являются бизнес-доменами. Они предоставляют технические возможности для взаимодействия bounded contexts.

## 2. Карта bounded contexts

```mermaid
flowchart LR
    CC["Customer & Consent<br/>Клиенты, идентификаторы и согласия"]
    PF["Patient Flow<br/>Запись, расписание и посещения"]
    CL["Clinical<br/>Лечение и клинические данные"]
    CF["Clinical Finance<br/>Счета клиник и взаиморасчёты"]
    BF["Banking & Fintech<br/>Кредиты, счета и платежные продукты"]
    AI["AI Diagnostics<br/>Исследования и результаты AI"]
    PH["Pharmacy<br/>Препараты, остатки и заказы"]
    MD["Medical Devices<br/>Оборудование и телеметрия"]
    CR["Corporate Resources<br/>Персонал, закупки и ресурсы"]
    ADP["Analytical Data Products<br/>Агрегаты, метрики и витрины"]

    CC -->|"CustomerRegistered<br/>ConsentGranted<br/>ConsentRevoked"| PF
    CC -->|"CustomerRegistered<br/>ConsentChanged"| CL
    CC -->|"CustomerRegistered<br/>ConsentChanged"| BF
    CC -->|"ConsentChanged"| PH

    PF -->|"AppointmentScheduled<br/>VisitStarted<br/>VisitCompleted"| CL
    PF -->|"VisitCompleted"| CF
    PF -->|"AppointmentScheduled"| ADP

    CL -->|"ClinicalEncounterCompleted<br/>DiagnosticStudyRequested"| AI
    CL -->|"TreatmentCompleted<br/>MedicalServiceProvided"| CF
    CL -->|"MedicationPrescribed"| PH
    CL -->|"DeviceMeasurementRequested"| MD
    CL -->|"Разрешённые обезличенные агрегаты"| ADP

    AI -->|"AIStudyCompleted<br/>AIResultRejected"| CL
    AI -->|"AIStudyCompleted"| ADP

    CF -->|"InvoiceIssued<br/>PaymentRequested"| BF
    CF -->|"InvoiceIssued<br/>InvoicePaid"| ADP

    BF -->|"PaymentCompleted<br/>PaymentFailed"| CF
    BF -->|"CreditAgreementCreated<br/>CreditAgreementClosed"| ADP

    PH -->|"MedicationReserved<br/>MedicationDispensed<br/>StockLevelChanged"| CL
    PH -->|"StockLevelChanged<br/>OrderCompleted"| ADP

    MD -->|"DeviceMeasurementReceived<br/>DeviceFaultDetected"| CL
    MD -->|"DeviceMeasurementReceived<br/>DeviceStatusChanged"| ADP

    CR -->|"EmployeeAssigned<br/>PurchaseOrderCreated"| PF
    CR -->|"EmployeeAssigned<br/>ResourceAvailabilityChanged"| CL
    CR -->|"ResourceAvailabilityChanged"| ADP

    classDef core fill:#ffd966,stroke:#333,stroke-width:2px
    classDef supporting fill:#cfe2f3,stroke:#333,stroke-width:1px
    classDef analytics fill:#d9ead3,stroke:#333,stroke-width:1px

    class PF,CL,BF core
    class CC,CF,AI,PH,MD,CR supporting
    class ADP analytics
```

## 3. Классификация доменов

| Bounded context | Тип поддомена | Причина выделения |
|---|---|---|
| Customer & Consent | Supporting | Предоставляет единый профиль клиента и управляет согласиями |
| Patient Flow | Core | Управляет основным процессом взаимодействия пациента с клиникой |
| Clinical | Core | Содержит ключевую медицинскую бизнес-логику |
| Clinical Finance | Supporting | Связывает оказанные медицинские услуги со счетами и оплатами |
| Banking & Fintech | Core | Управляет банковскими продуктами, кредитованием и платежными сценариями |
| AI Diagnostics | Supporting | Выполняет AI-исследования и возвращает результат клиническому домену |
| Pharmacy | Supporting | Управляет препаратами, остатками, резервированием и выдачей |
| Medical Devices | Supporting | Управляет подключённым оборудованием, измерениями и техническим состоянием |
| Corporate Resources | Supporting | Управляет персоналом, закупками и доступностью ресурсов |
| Analytical Data Products | Supporting | Формирует аналитические модели и дата-продукты из опубликованных событий |

Generic-поддомены, такие как Identity and Access Management, Notification, Audit и Observability, реализуются как платформенные сервисы и не владеют бизнес-сущностями.

## 4. Описание bounded contexts

### 4.1. Customer & Consent

**Ответственность**

- регистрация клиента;
- управление глобальным идентификатором клиента;
- контактные данные;
- подтверждение личности;
- согласия на обработку данных;
- отзыв согласий;
- связь внешних идентификаторов одного клиента.

**Источник истины**

Контекст является единственным источником истины для профиля клиента и статуса его согласий.

**Ключевые понятия**

- Customer;
- CustomerIdentity;
- ContactInformation;
- Consent;
- ExternalIdentity.

**Публикуемые события**

- `CustomerRegistered`;
- `CustomerProfileUpdated`;
- `ExternalIdentityLinked`;
- `ConsentGranted`;
- `ConsentRevoked`.

**Основные потребители**

- Patient Flow;
- Clinical;
- Banking & Fintech;
- Pharmacy;
- Analytical Data Products.

Контекст не публикует избыточные персональные данные. Consumers получают только минимально необходимую информацию.

---

### 4.2. Patient Flow

**Ответственность**

- расписания врачей и кабинетов;
- доступные временные интервалы;
- запись пациента;
- перенос и отмена записи;
- регистрация прибытия;
- очередь;
- начало и завершение посещения.

**Источник истины**

Контекст является источником истины для записи пациента и состояния посещения.

**Ключевые понятия**

- Schedule;
- TimeSlot;
- Appointment;
- Visit;
- Queue;
- PractitionerAssignment.

**Публикуемые события**

- `AppointmentScheduled`;
- `AppointmentRescheduled`;
- `AppointmentCancelled`;
- `PatientArrived`;
- `VisitStarted`;
- `VisitCompleted`.

**Основные потребители**

- Clinical;
- Clinical Finance;
- Corporate Resources;
- Analytical Data Products.

---

### 4.3. Clinical

**Ответственность**

- клинический случай;
- медицинское посещение;
- назначения;
- диагнозы;
- лечебный план;
- направления на исследования;
- результаты клинических процедур;
- медицинские документы.

**Источник истины**

Контекст является источником истины для клинических данных.

**Ключевые понятия**

- ClinicalEncounter;
- MedicalRecord;
- Diagnosis;
- TreatmentPlan;
- Prescription;
- DiagnosticOrder.

**Публикуемые события**

- `ClinicalEncounterStarted`;
- `DiagnosisRecorded`;
- `TreatmentPlanCreated`;
- `MedicationPrescribed`;
- `DiagnosticStudyRequested`;
- `MedicalServiceProvided`;
- `ClinicalEncounterCompleted`.

**Основные потребители**

- AI Diagnostics;
- Clinical Finance;
- Pharmacy;
- Medical Devices.

Clinical не публикует медицинские карты, результаты исследований и изображения в общий аналитический контур.

В Analytical Data Products могут передаваться только:

- обезличенные агрегаты;
- операционные метрики;
- разрешённые классификаторы;
- статистика без возможности восстановления личности пациента.

---

### 4.4. Clinical Finance

**Ответственность**

- тарификация медицинских услуг;
- формирование счета;
- скидки и льготы;
- взаиморасчёты с клиниками;
- контроль задолженности;
- связь услуги с оплатой.

**Источник истины**

Контекст является источником истины для медицинского счета и его состояния.

**Ключевые понятия**

- MedicalInvoice;
- InvoiceLine;
- Tariff;
- Discount;
- Settlement;
- Debt.

**Публикуемые события**

- `InvoiceIssued`;
- `InvoiceAdjusted`;
- `PaymentRequested`;
- `InvoicePaid`;
- `DebtRegistered`;
- `SettlementCompleted`.

**Основные потребители**

- Banking & Fintech;
- Analytical Data Products.

Контекст не выполняет банковскую операцию самостоятельно. Он инициирует оплату, а результат получает из Banking & Fintech.

---

### 4.5. Banking & Fintech

**Ответственность**

- банковские счета;
- платежи;
- кредитные заявки;
- кредитные договоры;
- графики платежей;
- задолженность по кредитам;
- финансовые транзакции.

**Источник истины**

Контекст является источником истины для банковских продуктов и статуса финансовых операций.

**Ключевые понятия**

- Payment;
- BankAccount;
- CreditApplication;
- CreditAgreement;
- RepaymentSchedule;
- FinancialTransaction.

**Публикуемые события**

- `PaymentCompleted`;
- `PaymentFailed`;
- `CreditApplicationSubmitted`;
- `CreditApplicationApproved`;
- `CreditApplicationRejected`;
- `CreditAgreementCreated`;
- `CreditPaymentReceived`;
- `CreditAgreementClosed`.

**Основные потребители**

- Clinical Finance;
- Analytical Data Products;
- Customer & Consent — только в сценариях обновления финансового профиля, разрешённых политиками доступа.

---

### 4.6. AI Diagnostics

**Ответственность**

- создание задания на AI-исследование;
- подготовка разрешённых входных данных;
- запуск модели;
- хранение версии модели;
- регистрация результата;
- контроль качества;
- подтверждение или отклонение результата специалистом.

**Источник истины**

Контекст является источником истины для выполнения AI-исследования и технического результата модели.

Окончательное медицинское решение остаётся в Clinical.

**Ключевые понятия**

- AIStudy;
- ModelVersion;
- InferenceRequest;
- AIResult;
- ValidationDecision.

**Публикуемые события**

- `AIStudyRequested`;
- `AIStudyStarted`;
- `AIStudyCompleted`;
- `AIStudyFailed`;
- `AIResultAccepted`;
- `AIResultRejected`.

**Основные потребители**

- Clinical;
- Analytical Data Products.

---

### 4.7. Pharmacy

**Ответственность**

- каталог препаратов;
- остатки;
- резервирование;
- заказ;
- выдача препарата;
- поставки;
- контроль срока годности.

**Источник истины**

Контекст является источником истины для фармацевтического остатка и состояния заказа.

**Ключевые понятия**

- Medication;
- PharmacyStock;
- Reservation;
- PharmacyOrder;
- Dispensing;
- Supply.

**Публикуемые события**

- `MedicationReserved`;
- `MedicationReservationFailed`;
- `MedicationDispensed`;
- `PharmacyOrderCreated`;
- `PharmacyOrderCompleted`;
- `StockLevelChanged`;
- `MedicationExpired`.

**Основные потребители**

- Clinical;
- Analytical Data Products.

Внешние аптечные партнёры подключаются через Anti-Corruption Layer. Их модель заказа и статусов не становится внутренней моделью Pharmacy.

---

### 4.8. Medical Devices

**Ответственность**

- регистрация оборудования;
- привязка устройства к клинике;
- состояние устройства;
- получение измерений;
- техническое обслуживание;
- регистрация неисправностей.

**Источник истины**

Контекст является источником истины для технического состояния устройства и принятых измерений.

**Ключевые понятия**

- MedicalDevice;
- DeviceAssignment;
- Measurement;
- DeviceStatus;
- MaintenanceRequest;
- DeviceFault.

**Публикуемые события**

- `MedicalDeviceRegistered`;
- `DeviceAssigned`;
- `DeviceMeasurementReceived`;
- `DeviceStatusChanged`;
- `DeviceFaultDetected`;
- `DeviceMaintenanceCompleted`.

**Основные потребители**

- Clinical;
- Corporate Resources;
- Analytical Data Products.

Производитель оборудования подключается через адаптер, который преобразует внешний протокол в внутреннюю модель Medical Devices.

---

### 4.9. Corporate Resources

**Ответственность**

- сотрудники;
- квалификации;
- подразделения;
- назначение персонала;
- закупки;
- оборудование и материальные ресурсы;
- доступность ресурсов.

**Источник истины**

Контекст является источником истины для организационной структуры и корпоративных ресурсов.

**Ключевые понятия**

- Employee;
- Qualification;
- OrganizationUnit;
- Resource;
- PurchaseOrder;
- ResourceAllocation.

**Публикуемые события**

- `EmployeeRegistered`;
- `EmployeeAssigned`;
- `QualificationUpdated`;
- `ResourceAvailabilityChanged`;
- `PurchaseOrderCreated`;
- `PurchaseOrderCompleted`.

**Основные потребители**

- Patient Flow;
- Clinical;
- Medical Devices;
- Analytical Data Products.

---

### 4.10. Analytical Data Products

**Ответственность**

- приём разрешённых доменных событий;
- формирование аналитических моделей;
- расчёт метрик;
- публикация дата-продуктов;
- контроль качества данных;
- управление версиями аналитических контрактов.

**Источник истины**

Контекст является источником истины для опубликованных аналитических показателей, но не для операционных сущностей.

Например:

- источником истины для платежа остаётся Banking & Fintech;
- источником истины для посещения остаётся Patient Flow;
- Analytical Data Products владеет только аналитической проекцией этих данных.

**Ключевые понятия**

- DataProduct;
- Metric;
- Dimension;
- AnalyticalDataset;
- QualityRule;
- Publication.

**Публикуемые события**

- `DataProductPublished`;
- `DataProductUpdated`;
- `DataQualityViolationDetected`;
- `DataProductDeprecated`.

**Основные потребители**

- Self-Service Analytics Portal;
- Power BI;
- корпоративная отчётность;
- Data Governance.

## 5. Context Map

| Upstream-контекст | Downstream-контекст | Тип отношений | Способ интеграции |
|---|---|---|---|
| Customer & Consent | Patient Flow | Customer/Supplier | Доменные события и API проверки согласия |
| Customer & Consent | Clinical | Customer/Supplier | События согласий и минимальный профиль |
| Patient Flow | Clinical | Published Language | События записи и посещения |
| Clinical | AI Diagnostics | Customer/Supplier | Команда через API, результат через события |
| Clinical | Pharmacy | Published Language | События назначений |
| Clinical | Medical Devices | Customer/Supplier | Запрос измерения и события результата |
| Clinical | Clinical Finance | Published Language | События оказанных услуг |
| Clinical Finance | Banking & Fintech | Customer/Supplier | Запрос оплаты и события результата |
| Pharmacy Partner | Pharmacy | Anti-Corruption Layer | B2B API и преобразование внешней модели |
| Device Vendor | Medical Devices | Anti-Corruption Layer | Адаптер протокола оборудования |
| Все бизнес-контексты | Analytical Data Products | Open Host Service / Published Language | Версионируемые доменные события |
| Analytical Data Products | Self-Service Portal | Open Host Service | Query API и семантическая модель |

## 6. Правила взаимодействия контекстов

### 6.1. Владение данными

Каждая бизнес-сущность имеет один контекст-источник истины.

Другие контексты могут хранить:

- идентификатор сущности;
- локальную проекцию;
- snapshot необходимых полей;
- статус, полученный из события.

Другие контексты не могут напрямую изменять данные источника истины.

### 6.2. Прямой доступ к базе данных

Запрещаются:

- чтение таблиц другого bounded context;
- общие схемы БД;
- общие JPA-сущности;
- внешние ключи между БД контекстов;
- изменение данных другого контекста через SQL.

### 6.3. Синхронная интеграция

Синхронный API применяется, когда вызывающей стороне необходим немедленный результат:

- проверка разрешения;
- резервирование;
- валидация возможности операции;
- получение актуального состояния перед критичной командой.

### 6.4. Асинхронная интеграция

События применяются для передачи свершившегося бизнес-факта:

- пациент зарегистрирован;
- посещение завершено;
- счёт сформирован;
- платёж выполнен;
- кредитный договор создан;
- AI-исследование завершено;
- препарат выдан;
- измерение получено.

### 6.5. Стабильность контрактов

События являются публичным контрактом контекста.

Для них обязательны:

- владелец;
- описание семантики;
- версия;
- Schema Registry;
- проверка совместимости;
- уникальный идентификатор события;
- время возникновения;
- идентификатор агрегата;
- correlation ID;
- защита чувствительных данных.

## 7. Границы медицинских данных

Clinical является изолированным bounded context.

Без специального разрешения за его пределы не передаются:

- содержимое медицинской карты;
- текст истории болезни;
- результаты анализов;
- диагностические заключения;
- медицинские изображения;
- необезличенные результаты AI-исследований.

В Analytical Data Products могут поступать только заранее утверждённые события и агрегаты, например:

- количество посещений;
- средняя длительность приёма;
- загрузка отделения;
- количество выполненных исследований;
- доля повторных обращений;
- статистика использования оборудования.

Политика строится по принципу `deny by default`.

## 8. Вывод

Разделение на bounded contexts позволяет:

- закрепить владельца каждой бизнес-модели;
- исключить общую модель данных для всей компании;
- независимо развивать медицинское, банковское и фармацевтическое направления;
- ограничить распространение чувствительной информации;
- заменить интеграцию через общую БД и Camel на явные API и события;
- независимо масштабировать наиболее нагруженные домены;
- подключать новых партнёров через Anti-Corruption Layer;
- формировать аналитические дата-продукты без переноса операционной логики в DWH.
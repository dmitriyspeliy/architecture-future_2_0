# Каталог доменных событий системы «Будущее 2.0»

## 1. Назначение документа

Документ описывает ключевые доменные и интеграционные события bounded contexts системы «Будущее 2.0».

Для каждого события определены:

- название;
- bounded context — источник;
- агрегат-источник;
- бизнес-семантика;
- основные подписчики;
- минимальный контракт;
- ограничения по передаваемым данным.

Каталог используется как основа для:

- Event Storming;
- проектирования Kafka topics;
- регистрации схем в Schema Registry;
- разработки producer и consumer;
- contract testing;
- построения аналитических дата-продуктов;
- управления версиями интеграционных контрактов.

## 2. Доменные и интеграционные события

### 2.1. Доменное событие

Доменное событие фиксирует значимый бизнес-факт, который произошёл внутри bounded context.

Примеры:

```text
AppointmentScheduled
PaymentCompleted
CreditAgreementCreated
AIStudyCompleted
MedicationDispensed
```

Доменное событие создаётся агрегатом после успешного изменения его состояния.

### 2.2. Интеграционное событие

Интеграционное событие является публичным контрактом bounded context и предназначено для внешних consumers.

Внутреннее доменное событие может содержать больше информации, чем интеграционное.

Например, внутреннее событие Clinical может содержать медицинские сведения, но публичное интеграционное событие должно включать только минимальный разрешённый набор данных.

### 2.3. Команда и событие

Команда выражает намерение выполнить действие:

```text
ScheduleAppointment
CreatePayment
StartAIStudy
ReserveMedication
```

Событие фиксирует уже произошедший факт:

```text
AppointmentScheduled
PaymentCreated
AIStudyStarted
MedicationReserved
```

События называются в прошедшем времени и не требуют выполнения действия от конкретного consumer.

## 3. Общий конверт события

Все публичные события используют единый технический envelope.

```json
{
  "eventId": "4cbec177-4a76-49fa-a388-75c9b9b42659",
  "eventType": "AppointmentScheduled",
  "eventVersion": 1,
  "occurredAt": "2026-07-11T09:30:00Z",
  "producer": "patient-flow",
  "aggregateType": "Appointment",
  "aggregateId": "0b58f428-7159-47fc-b116-8bde94268577",
  "aggregateVersion": 3,
  "correlationId": "a1d021c6-dde4-4c2e-b1be-b113110bc50e",
  "causationId": "73b2e0a9-09bf-48e9-93c5-ab3c923a564e",
  "regionId": "ru-siberia",
  "tenantId": "future-clinic-01",
  "traceId": "c49141763ab84286a99e27c378b2c73d",
  "payload": {}
}
```

### 3.1. Обязательные поля

| Поле | Назначение |
|---|---|
| `eventId` | Глобально уникальный идентификатор события |
| `eventType` | Название события |
| `eventVersion` | Версия публичного контракта |
| `occurredAt` | Время возникновения бизнес-факта |
| `producer` | Сервис или bounded context — источник |
| `aggregateType` | Тип агрегата-источника |
| `aggregateId` | Идентификатор агрегата |
| `aggregateVersion` | Версия состояния агрегата |
| `correlationId` | Идентификатор общего бизнес-процесса |
| `causationId` | Идентификатор команды или события-причины |
| `regionId` | Регион обработки данных |
| `tenantId` | Организация или юридический контур |
| `traceId` | Идентификатор distributed trace |
| `payload` | Минимальные бизнес-данные события |

### 3.2. Partition key

По умолчанию Kafka partition key соответствует:

```text
aggregateId
```

Это сохраняет порядок событий одного агрегата.

Для отдельных потоков может использоваться другой стабильный бизнес-ключ:

```text
customerId
patientId
deviceId
accountId
```

Выбранный partition key должен быть закреплён в контракте топика.

## 4. Общие требования к событиям

### 4.1. Неизменяемость

После публикации событие не изменяется.

Исправление выполняется через новое событие:

```text
InvoiceAdjusted
ClinicalEncounterAmended
StockCorrected
```

### 4.2. Минимальный контракт

Событие содержит только данные, необходимые большинству consumers.

Не следует публиковать:

- полную структуру агрегата;
- внутреннюю структуру таблиц;
- технические поля ORM;
- персональные данные без необходимости;
- медицинские документы;
- бинарные файлы;
- диагностические изображения;
- секреты и токены.

### 4.3. Идемпотентность

Consumer должен сохранять обработанные `eventId` либо использовать иной механизм deduplication.

Повторная доставка события не должна приводить к повторному выполнению бизнес-операции.

### 4.4. Версионирование

Для схем применяется контроль совместимости через Schema Registry.

Допустимы:

- добавление необязательного поля;
- добавление нового значения перечисления при готовности consumers;
- расширение metadata без изменения семантики.

Несовместимые изменения требуют новой major-версии события.

Пример:

```text
future.patient-flow.appointment-scheduled.v1
future.patient-flow.appointment-scheduled.v2
```

### 4.5. Публикация

Состояние агрегата и запись события в Outbox сохраняются в одной локальной транзакции.

```text
Domain transaction
├── update aggregate
└── insert outbox event
```

Отдельный publisher отправляет Outbox-запись в событийную платформу.

## 5. Сводная матрица событий

| Событие | Источник | Основные подписчики |
|---|---|---|
| `CustomerRegistered` | Customer & Consent | Patient Flow, Clinical, Banking & Fintech |
| `CustomerProfileUpdated` | Customer & Consent | Patient Flow, Banking & Fintech |
| `ConsentGranted` | Customer & Consent | Clinical, AI Diagnostics, Pharmacy |
| `ConsentRevoked` | Customer & Consent | Clinical, AI Diagnostics, Pharmacy, Analytical Data Products |
| `AppointmentScheduled` | Patient Flow | Clinical, Corporate Resources, Analytical Data Products |
| `AppointmentRescheduled` | Patient Flow | Clinical, Corporate Resources, Analytical Data Products |
| `AppointmentCancelled` | Patient Flow | Clinical, Corporate Resources, Analytical Data Products |
| `PatientArrived` | Patient Flow | Clinical |
| `VisitStarted` | Patient Flow | Clinical, Analytical Data Products |
| `VisitCompleted` | Patient Flow | Clinical Finance, Analytical Data Products |
| `ClinicalEncounterStarted` | Clinical | Внутренние клинические consumers |
| `MedicalServiceProvided` | Clinical | Clinical Finance |
| `MedicationPrescribed` | Clinical | Pharmacy |
| `DiagnosticStudyRequested` | Clinical | AI Diagnostics, Medical Devices |
| `ClinicalEncounterCompleted` | Clinical | Analytical Data Products — только разрешённый агрегат |
| `InvoiceIssued` | Clinical Finance | Banking & Fintech, Analytical Data Products |
| `PaymentRequested` | Clinical Finance | Banking & Fintech |
| `InvoicePaid` | Clinical Finance | Analytical Data Products |
| `DebtRegistered` | Clinical Finance | Banking & Fintech, Analytical Data Products |
| `PaymentCompleted` | Banking & Fintech | Clinical Finance, Analytical Data Products |
| `PaymentFailed` | Banking & Fintech | Clinical Finance |
| `CreditApplicationApproved` | Banking & Fintech | Credit process manager |
| `CreditApplicationRejected` | Banking & Fintech | Analytical Data Products |
| `CreditAgreementCreated` | Banking & Fintech | Analytical Data Products |
| `CreditPaymentReceived` | Banking & Fintech | Analytical Data Products |
| `CreditAgreementClosed` | Banking & Fintech | Analytical Data Products |
| `AIStudyStarted` | AI Diagnostics | Clinical |
| `AIStudyCompleted` | AI Diagnostics | Clinical, Analytical Data Products |
| `AIStudyFailed` | AI Diagnostics | Clinical, SRE |
| `AIResultAccepted` | AI Diagnostics | Clinical, Analytical Data Products |
| `AIResultRejected` | AI Diagnostics | Clinical, Analytical Data Products |
| `MedicationReserved` | Pharmacy | Clinical |
| `MedicationReservationFailed` | Pharmacy | Clinical |
| `MedicationDispensed` | Pharmacy | Clinical, Analytical Data Products |
| `StockLevelChanged` | Pharmacy | Analytical Data Products |
| `PharmacyOrderCompleted` | Pharmacy | Analytical Data Products |
| `DeviceMeasurementReceived` | Medical Devices | Clinical, Analytical Data Products |
| `DeviceStatusChanged` | Medical Devices | Clinical, Corporate Resources |
| `DeviceFaultDetected` | Medical Devices | Clinical, Corporate Resources |
| `DeviceMaintenanceCompleted` | Medical Devices | Clinical, Corporate Resources |
| `EmployeeAssigned` | Corporate Resources | Patient Flow, Clinical |
| `QualificationUpdated` | Corporate Resources | Patient Flow, Clinical |
| `ResourceAvailabilityChanged` | Corporate Resources | Patient Flow, Clinical |
| `PurchaseOrderCompleted` | Corporate Resources | Analytical Data Products |
| `DataProductPublished` | Analytical Data Products | Self-Service Portal, Power BI |
| `DataQualityViolationDetected` | Analytical Data Products | Data Product Owner, Data Governance |
| `DataProductDeprecated` | Analytical Data Products | Self-Service Portal, Power BI |

## 6. Customer & Consent

### 6.1. CustomerRegistered

| Характеристика | Значение |
|---|---|
| Источник | Customer & Consent |
| Агрегат | Customer |
| Семантика | В компании зарегистрирован новый клиент |
| Подписчики | Patient Flow, Clinical, Banking & Fintech |
| Классификация | Персональные данные, ограниченный доступ |

Минимальный payload:

```json
{
  "customerId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "customerType": "PERSON",
  "status": "ACTIVE",
  "registeredAt": "2026-07-11T09:30:00Z"
}
```

Полное имя, телефон, адрес и документ удостоверения личности в публичное событие не включаются.

---

### 6.2. CustomerProfileUpdated

| Характеристика | Значение |
|---|---|
| Источник | Customer & Consent |
| Агрегат | Customer |
| Семантика | Изменены атрибуты профиля клиента |
| Подписчики | Patient Flow, Banking & Fintech |
| Классификация | Персональные данные, ограниченный доступ |

Минимальный payload:

```json
{
  "customerId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "changedFields": [
    "primaryContact",
    "address"
  ],
  "updatedAt": "2026-07-11T09:35:00Z"
}
```

Consumer при необходимости получает разрешённое актуальное значение через защищённый API.

---

### 6.3. ConsentGranted

| Характеристика | Значение |
|---|---|
| Источник | Customer & Consent |
| Агрегат | Consent |
| Семантика | Клиент предоставил согласие на определённую цель обработки |
| Подписчики | Clinical, AI Diagnostics, Pharmacy |
| Классификация | Регуляторные данные |

Минимальный payload:

```json
{
  "consentId": "fb78bde7-3ec0-439d-909d-68b8a9319c1d",
  "customerId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "purpose": "AI_DIAGNOSTICS",
  "scope": [
    "DIAGNOSTIC_INPUT_PROCESSING"
  ],
  "grantedAt": "2026-07-11T09:40:00Z",
  "validUntil": "2027-07-11T09:40:00Z"
}
```

---

### 6.4. ConsentRevoked

| Характеристика | Значение |
|---|---|
| Источник | Customer & Consent |
| Агрегат | Consent |
| Семантика | Клиент отозвал ранее предоставленное согласие |
| Подписчики | Clinical, AI Diagnostics, Pharmacy, Analytical Data Products |
| Классификация | Регуляторные данные |
| Требование | Событие должно обрабатываться с повышенным приоритетом |

Минимальный payload:

```json
{
  "consentId": "fb78bde7-3ec0-439d-909d-68b8a9319c1d",
  "customerId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "purpose": "AI_DIAGNOSTICS",
  "revokedAt": "2026-07-11T10:00:00Z",
  "reasonCode": "CUSTOMER_REQUEST"
}
```

## 7. Patient Flow

### 7.1. AppointmentScheduled

| Характеристика | Значение |
|---|---|
| Источник | Patient Flow |
| Агрегат | Appointment |
| Семантика | Пациент записан на медицинскую услугу |
| Подписчики | Clinical, Corporate Resources, Analytical Data Products |
| Partition key | `appointmentId` |

Минимальный payload:

```json
{
  "appointmentId": "0b58f428-7159-47fc-b116-8bde94268577",
  "patientId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "serviceId": "service-cardiology-primary",
  "practitionerId": "employee-214",
  "locationId": "clinic-tomsk-01",
  "scheduledStart": "2026-07-14T08:00:00Z",
  "scheduledEnd": "2026-07-14T08:30:00Z"
}
```

---

### 7.2. AppointmentRescheduled

| Характеристика | Значение |
|---|---|
| Источник | Patient Flow |
| Агрегат | Appointment |
| Семантика | Время записи пациента изменено |
| Подписчики | Clinical, Corporate Resources, Analytical Data Products |

Минимальный payload:

```json
{
  "appointmentId": "0b58f428-7159-47fc-b116-8bde94268577",
  "previousStart": "2026-07-14T08:00:00Z",
  "newStart": "2026-07-15T10:00:00Z",
  "newEnd": "2026-07-15T10:30:00Z",
  "reasonCode": "PATIENT_REQUEST"
}
```

---

### 7.3. AppointmentCancelled

| Характеристика | Значение |
|---|---|
| Источник | Patient Flow |
| Агрегат | Appointment |
| Семантика | Запись пациента отменена |
| Подписчики | Clinical, Corporate Resources, Analytical Data Products |

Минимальный payload:

```json
{
  "appointmentId": "0b58f428-7159-47fc-b116-8bde94268577",
  "patientId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "cancelledAt": "2026-07-13T12:00:00Z",
  "reasonCode": "PATIENT_REQUEST",
  "cancelledBy": "PATIENT"
}
```

---

### 7.4. PatientArrived

| Характеристика | Значение |
|---|---|
| Источник | Patient Flow |
| Агрегат | Appointment |
| Семантика | Пациент зарегистрировал прибытие в клинику |
| Подписчики | Clinical |

Минимальный payload:

```json
{
  "appointmentId": "0b58f428-7159-47fc-b116-8bde94268577",
  "patientId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "locationId": "clinic-tomsk-01",
  "arrivedAt": "2026-07-15T09:52:00Z",
  "checkInMethod": "RECEPTION"
}
```

---

### 7.5. VisitStarted

| Характеристика | Значение |
|---|---|
| Источник | Patient Flow |
| Агрегат | Visit |
| Семантика | Фактическое посещение пациента началось |
| Подписчики | Clinical, Analytical Data Products |

Минимальный payload:

```json
{
  "visitId": "bff75f08-8c53-45dc-849e-3e9c2903bb1e",
  "appointmentId": "0b58f428-7159-47fc-b116-8bde94268577",
  "patientId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "practitionerId": "employee-214",
  "startedAt": "2026-07-15T10:01:00Z"
}
```

---

### 7.6. VisitCompleted

| Характеристика | Значение |
|---|---|
| Источник | Patient Flow |
| Агрегат | Visit |
| Семантика | Фактическое посещение пациента завершено |
| Подписчики | Clinical Finance, Analytical Data Products |

Минимальный payload:

```json
{
  "visitId": "bff75f08-8c53-45dc-849e-3e9c2903bb1e",
  "appointmentId": "0b58f428-7159-47fc-b116-8bde94268577",
  "patientId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "completedAt": "2026-07-15T10:28:00Z",
  "durationSeconds": 1620
}
```

Событие не содержит диагнозов, медицинских заметок и результатов исследований.

## 8. Clinical

События Clinical разделяются на:

- внутренние клинические события;
- ограниченные интеграционные события;
- обезличенные аналитические события.

Клинические события не публикуются в общекорпоративные топики без отдельной политики доступа.

### 8.1. ClinicalEncounterStarted

| Характеристика | Значение |
|---|---|
| Источник | Clinical |
| Агрегат | ClinicalEncounter |
| Семантика | Медицинский специалист начал клинический приём |
| Подписчики | Внутренние клинические consumers |
| Классификация | Медицинские данные |

Минимальный payload:

```json
{
  "encounterId": "eec1b47c-f3ae-4eb9-815b-5fdbdaaa451c",
  "visitId": "bff75f08-8c53-45dc-849e-3e9c2903bb1e",
  "patientId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "practitionerId": "employee-214",
  "startedAt": "2026-07-15T10:02:00Z"
}
```

---

### 8.2. MedicalServiceProvided

| Характеристика | Значение |
|---|---|
| Источник | Clinical |
| Агрегат | ClinicalEncounter |
| Семантика | В рамках посещения оказана тарифицируемая медицинская услуга |
| Подписчики | Clinical Finance |
| Классификация | Ограниченные медицинские данные |

Минимальный payload:

```json
{
  "serviceProvisionId": "service-provision-781",
  "encounterId": "eec1b47c-f3ae-4eb9-815b-5fdbdaaa451c",
  "visitId": "bff75f08-8c53-45dc-849e-3e9c2903bb1e",
  "patientId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "serviceCode": "CARDIOLOGY_PRIMARY",
  "quantity": 1,
  "providedAt": "2026-07-15T10:20:00Z"
}
```

Диагноз и текст медицинского заключения не передаются.

---

### 8.3. MedicationPrescribed

| Характеристика | Значение |
|---|---|
| Источник | Clinical |
| Агрегат | Prescription |
| Семантика | Медицинский специалист подписал назначение препарата |
| Подписчики | Pharmacy |
| Классификация | Медицинские данные, ограниченный маршрут |

Минимальный payload:

```json
{
  "prescriptionId": "prescription-419",
  "patientId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "medicationCode": "MED-001243",
  "quantity": 20,
  "validUntil": "2026-08-15T00:00:00Z",
  "prescribedAt": "2026-07-15T10:18:00Z"
}
```

---

### 8.4. DiagnosticStudyRequested

| Характеристика | Значение |
|---|---|
| Источник | Clinical |
| Агрегат | DiagnosticOrder |
| Семантика | Создано направление на диагностическое или AI-исследование |
| Подписчики | AI Diagnostics или Medical Devices |
| Классификация | Медицинские данные, ограниченный маршрут |

Минимальный payload:

```json
{
  "diagnosticOrderId": "diagnostic-order-114",
  "patientId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "studyType": "AI_CHEST_IMAGE_ANALYSIS",
  "priority": "NORMAL",
  "inputReference": "clinical-storage://input/91d77fc0",
  "requestedAt": "2026-07-15T10:15:00Z",
  "consentId": "fb78bde7-3ec0-439d-909d-68b8a9319c1d"
}
```

`inputReference` доступен только авторизованному consumer и не является публичной ссылкой.

---

### 8.5. ClinicalEncounterCompleted

| Характеристика | Значение |
|---|---|
| Источник | Clinical |
| Агрегат | ClinicalEncounter |
| Семантика | Клинический приём завершён |
| Подписчики | Внутренние consumers; Analytical Data Products получает отдельную обезличенную проекцию |
| Классификация | Медицинские данные |

Минимальный payload для клинического контура:

```json
{
  "encounterId": "eec1b47c-f3ae-4eb9-815b-5fdbdaaa451c",
  "visitId": "bff75f08-8c53-45dc-849e-3e9c2903bb1e",
  "patientId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "completedAt": "2026-07-15T10:25:00Z"
}
```

Для аналитического контура публикуется отдельное событие без `patientId`:

```json
{
  "locationId": "clinic-tomsk-01",
  "serviceCategory": "CARDIOLOGY",
  "completedAt": "2026-07-15T10:25:00Z",
  "durationSeconds": 1380
}
```

## 9. Clinical Finance

### 9.1. InvoiceIssued

| Характеристика | Значение |
|---|---|
| Источник | Clinical Finance |
| Агрегат | MedicalInvoice |
| Семантика | Счёт за медицинские услуги сформирован и предъявлен плательщику |
| Подписчики | Banking & Fintech, Analytical Data Products |

Минимальный payload:

```json
{
  "invoiceId": "invoice-522",
  "payerId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "visitId": "bff75f08-8c53-45dc-849e-3e9c2903bb1e",
  "amount": {
    "value": "3500.00",
    "currency": "RUB"
  },
  "dueAt": "2026-07-22T00:00:00Z",
  "issuedAt": "2026-07-15T10:35:00Z"
}
```

---

### 9.2. PaymentRequested

| Характеристика | Значение |
|---|---|
| Источник | Clinical Finance |
| Агрегат | MedicalInvoice |
| Семантика | Для счёта требуется выполнить платёж |
| Подписчики | Banking & Fintech |

Минимальный payload:

```json
{
  "paymentRequestId": "payment-request-811",
  "invoiceId": "invoice-522",
  "payerId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "amount": {
    "value": "3500.00",
    "currency": "RUB"
  },
  "idempotencyKey": "invoice-522-payment-1",
  "requestedAt": "2026-07-15T10:36:00Z"
}
```

---

### 9.3. InvoicePaid

| Характеристика | Значение |
|---|---|
| Источник | Clinical Finance |
| Агрегат | MedicalInvoice |
| Семантика | Счёт полностью оплачен |
| Подписчики | Analytical Data Products |

Минимальный payload:

```json
{
  "invoiceId": "invoice-522",
  "paymentId": "payment-992",
  "amount": {
    "value": "3500.00",
    "currency": "RUB"
  },
  "paidAt": "2026-07-15T10:37:00Z"
}
```

---

### 9.4. DebtRegistered

| Характеристика | Значение |
|---|---|
| Источник | Clinical Finance |
| Агрегат | MedicalInvoice |
| Семантика | По медицинскому счёту зарегистрирована задолженность |
| Подписчики | Banking & Fintech, Analytical Data Products |

Минимальный payload:

```json
{
  "debtId": "debt-171",
  "invoiceId": "invoice-522",
  "payerId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "amount": {
    "value": "3500.00",
    "currency": "RUB"
  },
  "registeredAt": "2026-07-23T00:00:00Z"
}
```

## 10. Banking & Fintech

### 10.1. PaymentCompleted

| Характеристика | Значение |
|---|---|
| Источник | Banking & Fintech |
| Агрегат | Payment |
| Семантика | Платёж успешно завершён |
| Подписчики | Clinical Finance, Analytical Data Products |

Минимальный payload:

```json
{
  "paymentId": "payment-992",
  "paymentRequestId": "payment-request-811",
  "invoiceId": "invoice-522",
  "amount": {
    "value": "3500.00",
    "currency": "RUB"
  },
  "completedAt": "2026-07-15T10:37:00Z",
  "externalTransactionId": "bank-tx-881991"
}
```

---

### 10.2. PaymentFailed

| Характеристика | Значение |
|---|---|
| Источник | Banking & Fintech |
| Агрегат | Payment |
| Семантика | Платёж не был выполнен |
| Подписчики | Clinical Finance |

Минимальный payload:

```json
{
  "paymentId": "payment-992",
  "paymentRequestId": "payment-request-811",
  "invoiceId": "invoice-522",
  "failedAt": "2026-07-15T10:37:00Z",
  "reasonCode": "INSUFFICIENT_FUNDS",
  "retryAllowed": true
}
```

---

### 10.3. CreditApplicationApproved

| Характеристика | Значение |
|---|---|
| Источник | Banking & Fintech |
| Агрегат | CreditApplication |
| Семантика | Кредитная заявка одобрена |
| Подписчики | Credit Agreement Process Manager |

Минимальный payload:

```json
{
  "creditApplicationId": "credit-application-114",
  "customerId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "approvedAmount": {
    "value": "500000.00",
    "currency": "RUB"
  },
  "termMonths": 24,
  "annualInterestRate": "14.50",
  "approvedAt": "2026-07-16T08:00:00Z",
  "validUntil": "2026-07-23T08:00:00Z"
}
```

---

### 10.4. CreditApplicationRejected

| Характеристика | Значение |
|---|---|
| Источник | Banking & Fintech |
| Агрегат | CreditApplication |
| Семантика | Кредитная заявка отклонена |
| Подписчики | Analytical Data Products |

Минимальный payload:

```json
{
  "creditApplicationId": "credit-application-114",
  "productCode": "CONSUMER_CREDIT",
  "rejectionCategory": "RISK_POLICY",
  "rejectedAt": "2026-07-16T08:00:00Z"
}
```

Подробные причины и параметры risk scoring в публичное событие не включаются.

---

### 10.5. CreditAgreementCreated

| Характеристика | Значение |
|---|---|
| Источник | Banking & Fintech |
| Агрегат | CreditAgreement |
| Семантика | На основании одобренной заявки создан кредитный договор |
| Подписчики | Analytical Data Products |

Минимальный payload:

```json
{
  "creditAgreementId": "credit-agreement-817",
  "creditApplicationId": "credit-application-114",
  "customerId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "principal": {
    "value": "500000.00",
    "currency": "RUB"
  },
  "termMonths": 24,
  "createdAt": "2026-07-16T08:10:00Z"
}
```

---

### 10.6. CreditPaymentReceived

| Характеристика | Значение |
|---|---|
| Источник | Banking & Fintech |
| Агрегат | CreditAgreement |
| Семантика | Платёж зачислен в погашение кредитного договора |
| Подписчики | Analytical Data Products |

Минимальный payload:

```json
{
  "creditAgreementId": "credit-agreement-817",
  "creditPaymentId": "credit-payment-913",
  "amount": {
    "value": "25000.00",
    "currency": "RUB"
  },
  "principalAmount": "19000.00",
  "interestAmount": "6000.00",
  "receivedAt": "2026-08-16T07:30:00Z"
}
```

---

### 10.7. CreditAgreementClosed

| Характеристика | Значение |
|---|---|
| Источник | Banking & Fintech |
| Агрегат | CreditAgreement |
| Семантика | Обязательства по кредитному договору полностью завершены |
| Подписчики | Analytical Data Products |

Минимальный payload:

```json
{
  "creditAgreementId": "credit-agreement-817",
  "closedAt": "2028-07-16T07:30:00Z",
  "closureReason": "FULL_REPAYMENT"
}
```

## 11. AI Diagnostics

### 11.1. AIStudyStarted

| Характеристика | Значение |
|---|---|
| Источник | AI Diagnostics |
| Агрегат | AIStudy |
| Семантика | Началось выполнение AI-исследования |
| Подписчики | Clinical |

Минимальный payload:

```json
{
  "aiStudyId": "ai-study-771",
  "diagnosticOrderId": "diagnostic-order-114",
  "modelId": "chest-analysis",
  "modelVersion": "3.4.1",
  "startedAt": "2026-07-15T10:18:00Z"
}
```

---

### 11.2. AIStudyCompleted

| Характеристика | Значение |
|---|---|
| Источник | AI Diagnostics |
| Агрегат | AIStudy |
| Семантика | Модель успешно завершила обработку исследования |
| Подписчики | Clinical, Analytical Data Products |
| Классификация | Медицинские данные |

Минимальный payload для Clinical:

```json
{
  "aiStudyId": "ai-study-771",
  "diagnosticOrderId": "diagnostic-order-114",
  "modelId": "chest-analysis",
  "modelVersion": "3.4.1",
  "resultReference": "ai-storage://result/71f118",
  "completedAt": "2026-07-15T10:19:20Z"
}
```

Минимальный аналитический payload:

```json
{
  "modelId": "chest-analysis",
  "modelVersion": "3.4.1",
  "studyType": "CHEST_IMAGE",
  "processingDurationMs": 80000,
  "completedAt": "2026-07-15T10:19:20Z",
  "regionId": "ru-siberia"
}
```

В аналитический поток не передаются `patientId`, изображения и медицинский результат.

---

### 11.3. AIStudyFailed

| Характеристика | Значение |
|---|---|
| Источник | AI Diagnostics |
| Агрегат | AIStudy |
| Семантика | AI-исследование завершилось технической ошибкой |
| Подписчики | Clinical, SRE |

Минимальный payload:

```json
{
  "aiStudyId": "ai-study-771",
  "diagnosticOrderId": "diagnostic-order-114",
  "modelId": "chest-analysis",
  "modelVersion": "3.4.1",
  "failureCategory": "MODEL_RUNTIME_ERROR",
  "retryAllowed": true,
  "failedAt": "2026-07-15T10:19:20Z"
}
```

---

### 11.4. AIResultAccepted

| Характеристика | Значение |
|---|---|
| Источник | AI Diagnostics |
| Агрегат | AIStudy |
| Семантика | Медицинский специалист подтвердил применимость AI-результата |
| Подписчики | Clinical, Analytical Data Products |

Минимальный payload:

```json
{
  "aiStudyId": "ai-study-771",
  "diagnosticOrderId": "diagnostic-order-114",
  "modelId": "chest-analysis",
  "modelVersion": "3.4.1",
  "acceptedAt": "2026-07-15T11:10:00Z"
}
```

---

### 11.5. AIResultRejected

| Характеристика | Значение |
|---|---|
| Источник | AI Diagnostics |
| Агрегат | AIStudy |
| Семантика | Медицинский специалист отклонил AI-результат |
| Подписчики | Clinical, Analytical Data Products |

Минимальный payload:

```json
{
  "aiStudyId": "ai-study-771",
  "diagnosticOrderId": "diagnostic-order-114",
  "modelId": "chest-analysis",
  "modelVersion": "3.4.1",
  "rejectionCategory": "INSUFFICIENT_QUALITY",
  "rejectedAt": "2026-07-15T11:10:00Z"
}
```

Медицинский комментарий специалиста в аналитическое событие не передаётся.

## 12. Pharmacy

### 12.1. MedicationReserved

| Характеристика | Значение |
|---|---|
| Источник | Pharmacy |
| Агрегат | MedicationReservation |
| Семантика | Требуемое количество препарата успешно зарезервировано |
| Подписчики | Clinical |

Минимальный payload:

```json
{
  "reservationId": "reservation-117",
  "prescriptionId": "prescription-419",
  "medicationCode": "MED-001243",
  "quantity": 20,
  "pharmacyId": "pharmacy-07",
  "expiresAt": "2026-07-16T10:00:00Z"
}
```

---

### 12.2. MedicationReservationFailed

| Характеристика | Значение |
|---|---|
| Источник | Pharmacy |
| Агрегат | MedicationReservation |
| Семантика | Резервирование препарата не выполнено |
| Подписчики | Clinical |

Минимальный payload:

```json
{
  "reservationId": "reservation-117",
  "prescriptionId": "prescription-419",
  "medicationCode": "MED-001243",
  "requestedQuantity": 20,
  "reasonCode": "INSUFFICIENT_STOCK",
  "failedAt": "2026-07-15T10:31:00Z"
}
```

---

### 12.3. MedicationDispensed

| Характеристика | Значение |
|---|---|
| Источник | Pharmacy |
| Агрегат | PharmacyStock |
| Семантика | Препарат выдан пациенту |
| Подписчики | Clinical, Analytical Data Products |

Минимальный payload:

```json
{
  "dispensingId": "dispensing-441",
  "reservationId": "reservation-117",
  "prescriptionId": "prescription-419",
  "medicationCode": "MED-001243",
  "quantity": 20,
  "pharmacyId": "pharmacy-07",
  "dispensedAt": "2026-07-15T12:00:00Z"
}
```

---

### 12.4. StockLevelChanged

| Характеристика | Значение |
|---|---|
| Источник | Pharmacy |
| Агрегат | PharmacyStock |
| Семантика | Изменился доступный остаток препарата |
| Подписчики | Analytical Data Products |

Минимальный payload:

```json
{
  "stockId": "stock-pharmacy-07-med-001243-batch-991",
  "pharmacyId": "pharmacy-07",
  "medicationCode": "MED-001243",
  "availableQuantity": 128,
  "reservedQuantity": 20,
  "reasonCode": "DISPENSING",
  "changedAt": "2026-07-15T12:00:00Z"
}
```

---

### 12.5. PharmacyOrderCompleted

| Характеристика | Значение |
|---|---|
| Источник | Pharmacy |
| Агрегат | PharmacyOrder |
| Семантика | Заказ аптечного партнёра завершён |
| Подписчики | Analytical Data Products |

Минимальный payload:

```json
{
  "pharmacyOrderId": "pharmacy-order-511",
  "partnerId": "partner-pharmacy-01",
  "lineCount": 3,
  "totalQuantity": 45,
  "completedAt": "2026-07-16T09:00:00Z"
}
```

## 13. Medical Devices

### 13.1. DeviceMeasurementReceived

| Характеристика | Значение |
|---|---|
| Источник | Medical Devices |
| Источник данных | Подключённое медицинское оборудование |
| Семантика | Платформа успешно приняла измерение от устройства |
| Подписчики | Clinical, Analytical Data Products |
| Классификация | Медицинские данные |

Минимальный payload для Clinical:

```json
{
  "measurementId": "measurement-911",
  "deviceId": "device-207",
  "patientId": "8f69e420-3509-4876-93bb-99c87ef5b7ae",
  "measurementType": "BLOOD_PRESSURE",
  "payloadReference": "device-storage://measurement/9917",
  "capturedAt": "2026-07-15T09:10:00Z",
  "receivedAt": "2026-07-15T09:10:04Z"
}
```

Минимальный аналитический payload:

```json
{
  "deviceType": "BLOOD_PRESSURE_MONITOR",
  "measurementType": "BLOOD_PRESSURE",
  "locationId": "clinic-tomsk-01",
  "capturedAt": "2026-07-15T09:10:00Z",
  "deliveryLatencyMs": 4000
}
```

---

### 13.2. DeviceStatusChanged

| Характеристика | Значение |
|---|---|
| Источник | Medical Devices |
| Агрегат | MedicalDevice |
| Семантика | Изменилось техническое состояние устройства |
| Подписчики | Clinical, Corporate Resources |

Минимальный payload:

```json
{
  "deviceId": "device-207",
  "previousStatus": "AVAILABLE",
  "newStatus": "MAINTENANCE_REQUIRED",
  "reasonCode": "SELF_DIAGNOSTIC_WARNING",
  "changedAt": "2026-07-15T09:20:00Z"
}
```

---

### 13.3. DeviceFaultDetected

| Характеристика | Значение |
|---|---|
| Источник | Medical Devices |
| Агрегат | MaintenanceRequest |
| Семантика | Зафиксирована неисправность медицинского устройства |
| Подписчики | Clinical, Corporate Resources |

Минимальный payload:

```json
{
  "faultId": "fault-418",
  "deviceId": "device-207",
  "faultType": "SENSOR_CALIBRATION_ERROR",
  "severity": "CRITICAL",
  "clinicalUseAllowed": false,
  "detectedAt": "2026-07-15T09:20:00Z"
}
```

---

### 13.4. DeviceMaintenanceCompleted

| Характеристика | Значение |
|---|---|
| Источник | Medical Devices |
| Агрегат | MaintenanceRequest |
| Семантика | Техническое обслуживание устройства завершено |
| Подписчики | Clinical, Corporate Resources |

Минимальный payload:

```json
{
  "maintenanceRequestId": "maintenance-813",
  "deviceId": "device-207",
  "result": "REPAIRED",
  "resultingDeviceStatus": "AVAILABLE",
  "completedAt": "2026-07-16T12:00:00Z"
}
```

## 14. Corporate Resources

### 14.1. EmployeeAssigned

| Характеристика | Значение |
|---|---|
| Источник | Corporate Resources |
| Агрегат | Employee |
| Семантика | Сотрудник назначен на роль или в подразделение |
| Подписчики | Patient Flow, Clinical |

Минимальный payload:

```json
{
  "employeeId": "employee-214",
  "organizationUnitId": "cardiology-department-01",
  "professionalRole": "CARDIOLOGIST",
  "locationId": "clinic-tomsk-01",
  "validFrom": "2026-07-01T00:00:00Z",
  "validUntil": null
}
```

---

### 14.2. QualificationUpdated

| Характеристика | Значение |
|---|---|
| Источник | Corporate Resources |
| Агрегат | Employee |
| Семантика | Изменилась профессиональная квалификация сотрудника |
| Подписчики | Patient Flow, Clinical |

Минимальный payload:

```json
{
  "employeeId": "employee-214",
  "qualificationCode": "CARDIOLOGY_SPECIALIST",
  "status": "ACTIVE",
  "validFrom": "2026-07-01",
  "validUntil": "2031-07-01"
}
```

---

### 14.3. ResourceAvailabilityChanged

| Характеристика | Значение |
|---|---|
| Источник | Corporate Resources |
| Агрегат | Resource |
| Семантика | Изменилась доступность кабинета, оборудования или другого ресурса |
| Подписчики | Patient Flow, Clinical |

Минимальный payload:

```json
{
  "resourceId": "room-cardiology-03",
  "resourceType": "CLINICAL_ROOM",
  "locationId": "clinic-tomsk-01",
  "previousStatus": "AVAILABLE",
  "newStatus": "UNAVAILABLE",
  "reasonCode": "PLANNED_MAINTENANCE",
  "changedAt": "2026-07-15T09:00:00Z"
}
```

---

### 14.4. PurchaseOrderCompleted

| Характеристика | Значение |
|---|---|
| Источник | Corporate Resources |
| Агрегат | PurchaseOrder |
| Семантика | Закупка полностью поставлена и принята |
| Подписчики | Analytical Data Products |

Минимальный payload:

```json
{
  "purchaseOrderId": "purchase-order-771",
  "supplierId": "supplier-314",
  "category": "MEDICAL_EQUIPMENT",
  "lineCount": 5,
  "totalAmount": {
    "value": "1850000.00",
    "currency": "RUB"
  },
  "completedAt": "2026-07-18T10:00:00Z"
}
```

## 15. Analytical Data Products

### 15.1. DataProductPublished

| Характеристика | Значение |
|---|---|
| Источник | Analytical Data Products |
| Агрегат | DataProduct |
| Семантика | Новая версия дата-продукта опубликована для потребителей |
| Подписчики | Self-Service Portal, Power BI, Data Catalog |

Минимальный payload:

```json
{
  "dataProductId": "data-product-clinic-load",
  "version": "2.1.0",
  "name": "Clinic Load Metrics",
  "ownerDomain": "patient-flow",
  "schemaReference": "schema-registry://data-product-clinic-load/2.1.0",
  "publishedAt": "2026-07-20T08:00:00Z",
  "classification": "INTERNAL"
}
```

---

### 15.2. DataQualityViolationDetected

| Характеристика | Значение |
|---|---|
| Источник | Analytical Data Products |
| Агрегат | DataPublication |
| Семантика | При проверке дата-продукта обнаружено нарушение качества |
| Подписчики | Data Product Owner, Data Governance, Platform Team |

Минимальный payload:

```json
{
  "dataProductId": "data-product-clinic-load",
  "dataProductVersion": "2.1.0",
  "qualityRuleId": "freshness-under-15-minutes",
  "severity": "CRITICAL",
  "observedValue": "42 minutes",
  "expectedValue": "15 minutes",
  "detectedAt": "2026-07-20T09:00:00Z",
  "publicationBlocked": true
}
```

---

### 15.3. DataProductDeprecated

| Характеристика | Значение |
|---|---|
| Источник | Analytical Data Products |
| Агрегат | DataProduct |
| Семантика | Версия дата-продукта объявлена устаревшей |
| Подписчики | Self-Service Portal, Power BI, Data Catalog |

Минимальный payload:

```json
{
  "dataProductId": "data-product-clinic-load",
  "deprecatedVersion": "1.4.0",
  "replacementVersion": "2.1.0",
  "deprecatedAt": "2026-07-20T08:00:00Z",
  "supportEndsAt": "2026-10-20T08:00:00Z"
}
```

## 16. Основные сквозные событийные процессы

### 16.1. Запись и посещение пациента

```text
CustomerRegistered
    │
    ▼
AppointmentScheduled
    │
    ▼
PatientArrived
    │
    ▼
VisitStarted
    │
    ▼
ClinicalEncounterStarted
    │
    ▼
MedicalServiceProvided
    │
    ▼
ClinicalEncounterCompleted
    │
    ▼
VisitCompleted
```

### 16.2. Оплата медицинской услуги

```text
MedicalServiceProvided
    │
    ▼
InvoiceIssued
    │
    ▼
PaymentRequested
    │
    ▼
PaymentCompleted
    │
    ▼
InvoicePaid
```

Альтернативный путь:

```text
PaymentRequested
    │
    ▼
PaymentFailed
    │
    ▼
повторная попытка или DebtRegistered
```

### 16.3. AI-исследование

```text
DiagnosticStudyRequested
    │
    ▼
AIStudyStarted
    │
    ├── AIStudyFailed
    │
    ▼
AIStudyCompleted
    │
    ├── AIResultAccepted
    │
    └── AIResultRejected
```

### 16.4. Выдача препарата

```text
MedicationPrescribed
    │
    ├── MedicationReservationFailed
    │
    ▼
MedicationReserved
    │
    ▼
MedicationDispensed
```

### 16.5. Кредитный процесс

```text
CreditApplicationSubmitted
    │
    ├── CreditApplicationRejected
    │
    ▼
CreditApplicationApproved
    │
    ▼
CreditAgreementCreated
    │
    ▼
CreditPaymentReceived
    │
    ▼
CreditAgreementClosed
```

### 16.6. Медицинское оборудование

```text
DeviceMeasurementReceived
```

или при неисправности:

```text
DeviceFaultDetected
    │
    ▼
DeviceStatusChanged
    │
    ▼
DeviceMaintenanceCompleted
    │
    ▼
DeviceStatusChanged
```

## 17. Политика чувствительных данных

### 17.1. Медицинские данные

В общие аналитические события запрещено включать:

- `patientId`;
- диагноз;
- текст медицинской карты;
- медицинское заключение;
- результат анализа;
- медицинское изображение;
- ссылку на необезличенный клинический документ.

Для аналитики публикуется отдельная обезличенная проекция.

### 17.2. Персональные данные

Не следует включать в публичные события:

- ФИО;
- номер телефона;
- адрес электронной почты;
- адрес проживания;
- паспортные данные;
- платёжные реквизиты.

Вместо этого передаётся внутренний идентификатор:

```text
customerId
patientId
employeeId
```

Доступ к расшифровке предоставляет только контекст-владелец.

### 17.3. Финансовые данные

Запрещено публиковать:

- полный номер банковской карты;
- секреты платёжной системы;
- CVV;
- приватные ключи;
- токены авторизации;
- полный банковский счёт без необходимости.

### 17.4. Ссылки на объекты

Если событие содержит ссылку на документ или бинарный объект, она должна быть:

- внутренней;
- недоступной без авторизации;
- ограниченной по области доступа;
- проверяемой через policy enforcement;
- не содержащей секрет непосредственно в URL.

## 18. Ошибки обработки

### 18.1. Повторная доставка

Consumer обязан проверять `eventId`.

```text
получено событие
→ проверка eventId
→ событие уже обработано?
    ├── да: подтвердить без повторной операции
    └── нет: обработать и сохранить eventId
```

### 18.2. Временная ошибка

Используется retry с ограниченным количеством попыток.

```text
main topic
→ retry-1
→ retry-2
→ retry-3
→ DLQ
```

### 18.3. Бизнес-ошибка

Бизнес-ошибка не должна бесконечно повторяться.

Примеры:

- отозвано согласие;
- назначение отменено;
- кредитная заявка отклонена;
- препарат отсутствует;
- устройство выведено из эксплуатации.

Для такого результата публикуется отдельное бизнес-событие.

### 18.4. Dead Letter Queue

Сообщение в DLQ должно содержать:

```json
{
  "originalEventId": "4cbec177-4a76-49fa-a388-75c9b9b42659",
  "originalEventType": "AppointmentScheduled",
  "consumer": "clinical-appointment-consumer",
  "failureCategory": "SCHEMA_VALIDATION_ERROR",
  "failedAt": "2026-07-11T09:31:00Z",
  "retryCount": 3
}
```

Чувствительный исходный payload не должен дублироваться в незащищённый DLQ.

## 19. Правила владения событиями

Producer bounded context отвечает за:

- семантику события;
- схему;
- совместимость;
- документацию;
- качество данных;
- публикацию;
- срок поддержки версии.

Consumer отвечает за:

- идемпотентность;
- обработку повторов;
- retry;
- DLQ;
- мониторинг lag;
- корректную реакцию на deprecation;
- хранение только необходимых данных.

Platform Team отвечает за:

- Kafka;
- Schema Registry;
- ACL;
- технические шаблоны;
- мониторинг;
- self-service создание топиков;
- стандартный Outbox publisher;
- инструменты replay.

Platform Team не владеет бизнес-семантикой событий.

## 20. Запрещённые практики

Не допускаются:

- событие `EntityUpdated` без бизнес-смысла;
- публикация полной строки таблицы;
- изменение существующего события без новой версии;
- использование общего топика для несвязанных доменов;
- бизнес-логика внутри Kafka Connect;
- прямое чтение Outbox-таблиц другого домена;
- хранение медицинского payload в общедоступном DLQ;
- зависимость consumer от порядка событий разных агрегатов;
- использование DWH как источника операционных доменных событий;
- синхронное ожидание обработки всеми consumers.

## 21. Вывод

Целевой каталог событий фиксирует явные бизнес-факты и владельцев интеграционных контрактов.

Основные свойства событийной модели:

- каждый факт публикуется контекстом — источником истины;
- consumers не получают прямой доступ к базе producer;
- события имеют стабильную бизнес-семантику;
- минимальный контракт снижает связанность доменов;
- чувствительные данные ограничиваются на уровне события;
- доставка проектируется с учётом повторов и eventual consistency;
- аналитические дата-продукты строятся из разрешённых событий;
- события заменяют скрытые связи через DWH и централизованную маршрутизацию Camel.
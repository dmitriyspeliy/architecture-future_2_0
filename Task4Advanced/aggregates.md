# Агрегаты доменной модели «Будущее 2.0»

## 1. Назначение документа

Документ описывает ключевые агрегаты bounded contexts системы «Будущее 2.0».

Для каждого агрегата определены:

- корень агрегата;
- идентификатор;
- внутренние сущности и value objects;
- границы транзакционной согласованности;
- основные бизнес-инварианты;
- публикуемые доменные события.

Агрегат является минимальной границей строгой согласованности.

Изменение агрегата выполняется в одной локальной транзакции. Согласованность между разными агрегатами и bounded contexts достигается через доменные события, саги и процессы eventual consistency.

## 2. Общие правила моделирования

### 2.1. Единственный корень агрегата

Внешний код изменяет состояние агрегата только через его корень.

Внутренние сущности агрегата:

- не сохраняются независимо;
- не изменяются напрямую извне;
- существуют только в рамках жизненного цикла агрегата.

### 2.2. Локальная транзакция

Одна бизнес-операция не должна требовать общей транзакции между несколькими bounded contexts.

Например, оплата медицинского счёта состоит из нескольких шагов:

1. Clinical Finance создаёт запрос на оплату.
2. Banking & Fintech выполняет платёж.
3. Banking & Fintech публикует результат.
4. Clinical Finance изменяет состояние счёта.

Общая распределённая транзакция между доменами не используется.

### 2.3. Ссылки между агрегатами

Один агрегат ссылается на другой только по идентификатору.

Допустимо:

```text
Appointment.patientId
MedicalInvoice.visitId
Payment.invoiceId
AIStudy.diagnosticOrderId
```

Не допускается хранение внутри агрегата полной изменяемой модели другого агрегата.

### 2.4. Идентификаторы

Основные идентификаторы создаются в формате UUID или другом глобально уникальном формате.

Пример:

```text
customerId
appointmentId
encounterId
invoiceId
paymentId
creditAgreementId
aiStudyId
pharmacyOrderId
deviceId
dataProductId
```

Для интеграций дополнительно могут храниться:

- `externalId`;
- `sourceSystem`;
- `partnerId`;
- `regionId`.

### 2.5. Конкурентные изменения

Агрегаты используют optimistic locking.

Каждый агрегат содержит поле:

```text
version
```

При конфликте версий операция отклоняется или повторяется на актуальном состоянии.

### 2.6. Публикация событий

Доменные события создаются внутри агрегата после успешного выполнения бизнес-операции.

Запись агрегата и события выполняется атомарно через Transactional Outbox.

## 3. Сводная таблица агрегатов

| Bounded context | Агрегат | Корень | Ключ |
|---|---|---|---|
| Customer & Consent | Customer | Customer | customerId |
| Customer & Consent | Consent | Consent | consentId |
| Patient Flow | Schedule | Schedule | scheduleId |
| Patient Flow | Appointment | Appointment | appointmentId |
| Patient Flow | Visit | Visit | visitId |
| Clinical | Clinical Encounter | ClinicalEncounter | encounterId |
| Clinical | Treatment Plan | TreatmentPlan | treatmentPlanId |
| Clinical | Prescription | Prescription | prescriptionId |
| Clinical | Diagnostic Order | DiagnosticOrder | diagnosticOrderId |
| Clinical Finance | Medical Invoice | MedicalInvoice | invoiceId |
| Clinical Finance | Settlement | Settlement | settlementId |
| Banking & Fintech | Payment | Payment | paymentId |
| Banking & Fintech | Credit Application | CreditApplication | creditApplicationId |
| Banking & Fintech | Credit Agreement | CreditAgreement | creditAgreementId |
| Banking & Fintech | Bank Account | BankAccount | accountId |
| AI Diagnostics | AI Study | AIStudy | aiStudyId |
| Pharmacy | Pharmacy Stock | PharmacyStock | stockId |
| Pharmacy | Medication Reservation | MedicationReservation | reservationId |
| Pharmacy | Pharmacy Order | PharmacyOrder | pharmacyOrderId |
| Medical Devices | Medical Device | MedicalDevice | deviceId |
| Medical Devices | Maintenance Request | MaintenanceRequest | maintenanceRequestId |
| Corporate Resources | Employee | Employee | employeeId |
| Corporate Resources | Resource | Resource | resourceId |
| Corporate Resources | Purchase Order | PurchaseOrder | purchaseOrderId |
| Analytical Data Products | Data Product | DataProduct | dataProductId |
| Analytical Data Products | Data Publication | DataPublication | publicationId |

## 4. Customer & Consent

### 4.1. Агрегат Customer

**Корень агрегата:** `Customer`

**Ключ:** `customerId`

**Назначение**

Представляет единый профиль клиента компании и связь его идентификаторов в различных бизнес-направлениях.

**Внутренние сущности**

- `ExternalIdentity`;
- `ContactPoint`.

**Value objects**

- `PersonName`;
- `BirthDate`;
- `Email`;
- `PhoneNumber`;
- `PostalAddress`;
- `CustomerStatus`.

**Пример структуры**

```text
Customer
├── customerId
├── name
├── birthDate
├── status
├── contacts[]
├── externalIdentities[]
└── version
```

**Инварианты**

1. `customerId` неизменяем после создания.
2. Один внешний идентификатор конкретной системы может быть связан только с одним клиентом.
3. Внешний идентификатор должен содержать `sourceSystem` и `externalId`.
4. Основной контакт должен быть подтверждён перед использованием в критичных операциях.
5. Закрытый профиль нельзя использовать для создания новых продуктов.
6. Объединение двух профилей выполняется отдельной контролируемой операцией.
7. Персональные данные не включаются целиком в публичные доменные события.

**Основные команды**

- `RegisterCustomer`;
- `UpdateCustomerProfile`;
- `AddContactPoint`;
- `VerifyContactPoint`;
- `LinkExternalIdentity`;
- `CloseCustomerProfile`.

**Публикуемые события**

- `CustomerRegistered`;
- `CustomerProfileUpdated`;
- `ContactPointVerified`;
- `ExternalIdentityLinked`;
- `CustomerProfileClosed`.

---

### 4.2. Агрегат Consent

**Корень агрегата:** `Consent`

**Ключ:** `consentId`

**Назначение**

Управляет отдельным согласием клиента на определённый способ обработки данных.

Согласие выделено в отдельный агрегат, потому что:

- имеет собственный жизненный цикл;
- может изменяться независимо от профиля;
- требует отдельного аудита;
- может иметь срок действия;
- может быть отозвано без изменения Customer.

**Внутренние сущности**

- `ConsentEvidence`;
- `ConsentRestriction`.

**Value objects**

- `ConsentPurpose`;
- `ConsentScope`;
- `LegalBasis`;
- `ValidityPeriod`;
- `ConsentStatus`.

**Пример структуры**

```text
Consent
├── consentId
├── customerId
├── purpose
├── scope
├── legalBasis
├── status
├── grantedAt
├── validUntil
├── restrictions[]
└── evidence
```

**Инварианты**

1. Согласие относится только к одному `customerId`.
2. Цель обработки должна быть определена явно.
3. Нельзя использовать согласие за пределами его scope.
4. Отозванное согласие нельзя повторно активировать — создаётся новое.
5. Срок действия не может завершаться раньше даты выдачи.
6. Отзыв должен сохранять причину, время и источник запроса.
7. Каждое изменение статуса подлежит аудиту.

**Основные команды**

- `GrantConsent`;
- `RevokeConsent`;
- `ExpireConsent`;
- `RestrictConsentScope`.

**Публикуемые события**

- `ConsentGranted`;
- `ConsentRevoked`;
- `ConsentExpired`;
- `ConsentScopeRestricted`.

## 5. Patient Flow

### 5.1. Агрегат Schedule

**Корень агрегата:** `Schedule`

**Ключ:** `scheduleId`

**Назначение**

Управляет расписанием специалиста, кабинета или другого ресурса.

**Внутренние сущности**

- `TimeSlot`;
- `ScheduleException`.

**Value objects**

- `TimeRange`;
- `ResourceReference`;
- `SlotStatus`;
- `RecurrenceRule`.

**Инварианты**

1. В рамках одного расписания интервалы не должны пересекаться.
2. Временной слот должен находиться внутри периода действия расписания.
3. Заблокированный слот нельзя использовать для новой записи.
4. Нельзя удалить слот, на который существует активная запись.
5. Изменение расписания не должно автоматически отменять существующие записи.
6. Расписание относится к одному региону и часовому поясу.

**Основные команды**

- `CreateSchedule`;
- `OpenTimeSlot`;
- `BlockTimeSlot`;
- `CloseTimeSlot`;
- `ChangeSchedulePeriod`.

**Публикуемые события**

- `ScheduleCreated`;
- `TimeSlotOpened`;
- `TimeSlotBlocked`;
- `ScheduleChanged`.

---

### 5.2. Агрегат Appointment

**Корень агрегата:** `Appointment`

**Ключ:** `appointmentId`

**Назначение**

Представляет запись пациента на медицинскую услугу.

**Value objects**

- `AppointmentStatus`;
- `AppointmentReason`;
- `TimeRange`;
- `ServiceReference`;
- `CancellationReason`.

**Пример структуры**

```text
Appointment
├── appointmentId
├── patientId
├── scheduleId
├── slotId
├── serviceId
├── practitionerId
├── startTime
├── endTime
├── status
└── version
```

**Инварианты**

1. Запись относится только к одному пациенту.
2. Запись резервирует один временной слот.
3. Нельзя подтвердить запись на уже занятый слот.
4. Время окончания должно быть позже времени начала.
5. Завершённую или отменённую запись нельзя перенести.
6. Нельзя создать Visit для отменённой записи.
7. Отмена после установленного срока должна содержать причину.
8. Изменение времени должно выполняться атомарно внутри агрегата Appointment и сопровождаться повторной проверкой доступности слота.

**Основные команды**

- `ScheduleAppointment`;
- `ConfirmAppointment`;
- `RescheduleAppointment`;
- `CancelAppointment`;
- `MarkPatientArrived`;
- `MarkPatientNoShow`.

**Публикуемые события**

- `AppointmentScheduled`;
- `AppointmentConfirmed`;
- `AppointmentRescheduled`;
- `AppointmentCancelled`;
- `PatientArrived`;
- `PatientNoShowRecorded`.

---

### 5.3. Агрегат Visit

**Корень агрегата:** `Visit`

**Ключ:** `visitId`

**Назначение**

Отражает фактическое посещение пациентом клиники.

**Value objects**

- `VisitStatus`;
- `QueuePosition`;
- `CheckInMethod`;
- `TimeRange`.

**Инварианты**

1. Visit создаётся только для существующей записи или допустимого сценария без записи.
2. Одно Appointment не может иметь более одного активного Visit.
3. Нельзя завершить Visit, который не был начат.
4. Время завершения не может быть раньше времени начала.
5. После завершения Visit его временные параметры не изменяются.
6. Клинические данные не входят в агрегат Visit.

**Основные команды**

- `RegisterVisit`;
- `PlaceInQueue`;
- `StartVisit`;
- `CompleteVisit`;
- `AbortVisit`.

**Публикуемые события**

- `VisitRegistered`;
- `PatientQueued`;
- `VisitStarted`;
- `VisitCompleted`;
- `VisitAborted`.

## 6. Clinical

### 6.1. Агрегат ClinicalEncounter

**Корень агрегата:** `ClinicalEncounter`

**Ключ:** `encounterId`

**Назначение**

Представляет отдельный клинический контакт пациента со специалистом.

**Внутренние сущности**

- `ClinicalNote`;
- `DiagnosisEntry`;
- `PerformedProcedure`.

**Value objects**

- `EncounterStatus`;
- `DiagnosisCode`;
- `ClinicalText`;
- `PractitionerReference`;
- `ConfidentialityLevel`.

**Инварианты**

1. Encounter относится только к одному пациенту.
2. Encounter связан с одним Visit или явно обозначенным внешним основанием.
3. Клиническую запись может изменять только авторизованный медицинский специалист.
4. Завершённый Encounter нельзя изменять напрямую.
5. Корректировка завершённой записи создаётся как отдельная версия или amendment.
6. Диагноз должен содержать автора и время фиксации.
7. Медицинская информация не включается в общие интеграционные события.
8. Публикация обезличенного агрегата допускается только после policy check.

**Основные команды**

- `StartClinicalEncounter`;
- `AddClinicalNote`;
- `RecordDiagnosis`;
- `RecordPerformedProcedure`;
- `CompleteClinicalEncounter`;
- `AmendClinicalEncounter`.

**Публикуемые события**

- `ClinicalEncounterStarted`;
- `DiagnosisRecorded`;
- `MedicalServiceProvided`;
- `ClinicalEncounterCompleted`;
- `ClinicalEncounterAmended`.

---

### 6.2. Агрегат TreatmentPlan

**Корень агрегата:** `TreatmentPlan`

**Ключ:** `treatmentPlanId`

**Назначение**

Управляет согласованным планом лечения пациента.

**Внутренние сущности**

- `TreatmentStep`;
- `TreatmentGoal`.

**Value objects**

- `TreatmentPlanStatus`;
- `ClinicalRecommendation`;
- `ValidityPeriod`.

**Инварианты**

1. План относится к одному пациенту.
2. Каждый шаг имеет порядок или правило выполнения.
3. Активировать можно только утверждённый план.
4. Завершённый план нельзя изменять.
5. Изменение активного плана создаёт новую версию.
6. План должен иметь ответственного медицинского специалиста.

**Основные команды**

- `CreateTreatmentPlan`;
- `AddTreatmentStep`;
- `ApproveTreatmentPlan`;
- `ActivateTreatmentPlan`;
- `CompleteTreatmentStep`;
- `CompleteTreatmentPlan`;
- `CancelTreatmentPlan`.

**Публикуемые события**

- `TreatmentPlanCreated`;
- `TreatmentPlanApproved`;
- `TreatmentPlanActivated`;
- `TreatmentStepCompleted`;
- `TreatmentPlanCompleted`;
- `TreatmentPlanCancelled`.

---

### 6.3. Агрегат Prescription

**Корень агрегата:** `Prescription`

**Ключ:** `prescriptionId`

**Назначение**

Представляет назначение лекарственного препарата.

**Внутренние сущности**

- `PrescriptionItem`.

**Value objects**

- `MedicationReference`;
- `Dosage`;
- `AdministrationRoute`;
- `TreatmentDuration`;
- `PrescriptionStatus`.

**Инварианты**

1. Назначение относится к одному пациенту.
2. Назначение должно иметь автора с необходимой квалификацией.
3. Дозировка и схема применения обязательны.
4. Отменённое назначение нельзя использовать для новой выдачи.
5. Срок действия назначения не может быть отрицательным.
6. Изменение дозировки после подписания создаёт новую версию.
7. Pharmacy получает только минимально необходимый контракт назначения.

**Основные команды**

- `CreatePrescription`;
- `SignPrescription`;
- `CancelPrescription`;
- `ExpirePrescription`.

**Публикуемые события**

- `MedicationPrescribed`;
- `PrescriptionSigned`;
- `PrescriptionCancelled`;
- `PrescriptionExpired`.

---

### 6.4. Агрегат DiagnosticOrder

**Корень агрегата:** `DiagnosticOrder`

**Ключ:** `diagnosticOrderId`

**Назначение**

Управляет направлением на диагностическое или AI-исследование.

**Value objects**

- `StudyType`;
- `DiagnosticOrderStatus`;
- `Priority`;
- `ClinicalIndication`.

**Инварианты**

1. Направление относится к одному пациенту.
2. Направление создаётся авторизованным медицинским специалистом.
3. Запущенное исследование нельзя отменить без причины.
4. Одно направление не должно быть исполнено повторно без явно разрешённого повторного запуска.
5. Результат AI не считается окончательным медицинским заключением.
6. Передача данных в AI Diagnostics выполняется только при наличии разрешённого основания.

**Основные команды**

- `CreateDiagnosticOrder`;
- `SubmitDiagnosticOrder`;
- `CancelDiagnosticOrder`;
- `MarkStudyInProgress`;
- `AttachDiagnosticResult`;
- `CompleteDiagnosticOrder`.

**Публикуемые события**

- `DiagnosticStudyRequested`;
- `DiagnosticOrderCancelled`;
- `DiagnosticStudyStarted`;
- `DiagnosticResultAttached`;
- `DiagnosticStudyCompleted`.

## 7. Clinical Finance

### 7.1. Агрегат MedicalInvoice

**Корень агрегата:** `MedicalInvoice`

**Ключ:** `invoiceId`

**Назначение**

Представляет счёт за оказанные медицинские услуги.

**Внутренние сущности**

- `InvoiceLine`;
- `InvoiceAdjustment`.

**Value objects**

- `Money`;
- `InvoiceStatus`;
- `TariffReference`;
- `Discount`;
- `TaxInformation`.

**Инварианты**

1. Счёт относится к одному плательщику.
2. Каждая строка счёта должна ссылаться на оказанную услугу.
3. Итоговая сумма равна сумме строк с учётом скидок и корректировок.
4. Сумма не может быть отрицательной.
5. Оплаченный счёт нельзя удалить.
6. Корректировка оплаченного счёта оформляется отдельной операцией.
7. Счёт считается оплаченным только после подтверждения Banking & Fintech.
8. Повторное событие об оплате не должно повторно изменять баланс.

**Основные команды**

- `CreateInvoice`;
- `AddInvoiceLine`;
- `ApplyDiscount`;
- `IssueInvoice`;
- `RequestPayment`;
- `RegisterPayment`;
- `AdjustInvoice`;
- `CancelInvoice`.

**Публикуемые события**

- `InvoiceCreated`;
- `InvoiceIssued`;
- `PaymentRequested`;
- `InvoicePaid`;
- `InvoiceAdjusted`;
- `InvoiceCancelled`;
- `DebtRegistered`.

---

### 7.2. Агрегат Settlement

**Корень агрегата:** `Settlement`

**Ключ:** `settlementId`

**Назначение**

Управляет взаиморасчётами между компанией, клиникой, партнёром или другим юридическим лицом.

**Внутренние сущности**

- `SettlementLine`.

**Value objects**

- `SettlementPeriod`;
- `Money`;
- `SettlementStatus`;
- `CounterpartyReference`.

**Инварианты**

1. Settlement относится к одному контрагенту и одному расчётному периоду.
2. Закрытый период нельзя изменять.
3. Итог равен сумме включённых операций.
4. Одна операция не может одновременно входить в два итоговых Settlement одного типа.
5. Завершение требует успешной сверки.

**Основные команды**

- `OpenSettlement`;
- `AddSettlementLine`;
- `ReconcileSettlement`;
- `CompleteSettlement`;
- `DisputeSettlement`.

**Публикуемые события**

- `SettlementOpened`;
- `SettlementReconciled`;
- `SettlementCompleted`;
- `SettlementDisputed`.

## 8. Banking & Fintech

### 8.1. Агрегат Payment

**Корень агрегата:** `Payment`

**Ключ:** `paymentId`

**Назначение**

Управляет выполнением одной платёжной операции.

**Внутренние сущности**

- `PaymentAttempt`.

**Value objects**

- `Money`;
- `PaymentStatus`;
- `PaymentMethod`;
- `PaymentPurpose`;
- `FailureReason`.

**Инварианты**

1. Сумма платежа должна быть положительной.
2. Валюта платежа неизменяема после создания.
3. Успешный платёж нельзя выполнить повторно.
4. Каждый внешний запрос содержит idempotency key.
5. Повторный запрос с тем же ключом возвращает существующий результат.
6. Завершённый платёж нельзя перевести обратно в статус обработки.
7. Неуспешная попытка не должна создавать повторное списание.
8. Максимальное число автоматических повторов ограничено.

**Основные команды**

- `CreatePayment`;
- `AuthorizePayment`;
- `CapturePayment`;
- `FailPayment`;
- `RetryPayment`;
- `RefundPayment`;
- `CancelPayment`.

**Публикуемые события**

- `PaymentCreated`;
- `PaymentAuthorized`;
- `PaymentCompleted`;
- `PaymentFailed`;
- `PaymentRefunded`;
- `PaymentCancelled`.

---

### 8.2. Агрегат CreditApplication

**Корень агрегата:** `CreditApplication`

**Ключ:** `creditApplicationId`

**Назначение**

Управляет рассмотрением кредитной заявки.

**Внутренние сущности**

- `ApplicantSnapshot`;
- `Assessment`;
- `RequestedProduct`.

**Value objects**

- `Money`;
- `CreditTerm`;
- `ApplicationStatus`;
- `RiskDecision`;
- `RejectionReason`.

**Инварианты**

1. Заявка относится к одному клиенту.
2. Сумма и срок должны находиться в допустимых пределах продукта.
3. Отправленная заявка не изменяется напрямую.
4. Решение должно ссылаться на версию модели или правило оценки.
5. Одобренная заявка имеет ограниченный срок действия.
6. Отклонённая заявка должна содержать причину.
7. Кредитный договор создаётся только по действующему одобрению.

**Основные команды**

- `CreateCreditApplication`;
- `SubmitCreditApplication`;
- `RecordAssessment`;
- `ApproveCreditApplication`;
- `RejectCreditApplication`;
- `ExpireCreditApproval`;
- `WithdrawCreditApplication`.

**Публикуемые события**

- `CreditApplicationCreated`;
- `CreditApplicationSubmitted`;
- `CreditApplicationApproved`;
- `CreditApplicationRejected`;
- `CreditApprovalExpired`;
- `CreditApplicationWithdrawn`.

---

### 8.3. Агрегат CreditAgreement

**Корень агрегата:** `CreditAgreement`

**Ключ:** `creditAgreementId`

**Назначение**

Представляет действующий кредитный договор и его финансовое состояние.

**Внутренние сущности**

- `RepaymentScheduleItem`;
- `CreditPayment`;
- `Penalty`.

**Value objects**

- `Money`;
- `InterestRate`;
- `CreditAgreementStatus`;
- `PaymentDueDate`.

**Инварианты**

1. Договор создаётся только на основании одобренной заявки.
2. Номер договора уникален.
3. Сумма выданного кредита не превышает одобренную.
4. График платежей должен покрывать всю задолженность.
5. Один входящий платёж не может быть учтён дважды.
6. Закрытие возможно только при нулевой задолженности.
7. Просрочка рассчитывается по утверждённому графику.
8. Изменение условий оформляется версией или дополнительным соглашением.

**Основные команды**

- `CreateCreditAgreement`;
- `ActivateCreditAgreement`;
- `RegisterCreditPayment`;
- `RegisterOverdue`;
- `RestructureCreditAgreement`;
- `CloseCreditAgreement`.

**Публикуемые события**

- `CreditAgreementCreated`;
- `CreditAgreementActivated`;
- `CreditPaymentReceived`;
- `CreditPaymentOverdue`;
- `CreditAgreementRestructured`;
- `CreditAgreementClosed`.

---

### 8.4. Агрегат BankAccount

**Корень агрегата:** `BankAccount`

**Ключ:** `accountId`

**Назначение**

Управляет банковским счётом и доступным остатком.

**Внутренние сущности**

- `AccountHold`.

**Value objects**

- `Money`;
- `AccountStatus`;
- `AccountNumber`;
- `HoldReason`.

**Инварианты**

1. Номер счёта уникален.
2. Валюта счёта неизменяема.
3. Закрытый счёт не принимает новые операции.
4. Заблокированная сумма не может быть потрачена.
5. Доступный остаток рассчитывается как баланс минус holds.
6. Финансовая проводка является неизменяемой записью.
7. Остаток изменяется только через подтверждённую финансовую операцию.

**Основные команды**

- `OpenBankAccount`;
- `PlaceHold`;
- `ReleaseHold`;
- `ApplyTransaction`;
- `BlockBankAccount`;
- `CloseBankAccount`.

**Публикуемые события**

- `BankAccountOpened`;
- `AccountHoldPlaced`;
- `AccountHoldReleased`;
- `AccountBalanceChanged`;
- `BankAccountBlocked`;
- `BankAccountClosed`.

## 9. AI Diagnostics

### 9.1. Агрегат AIStudy

**Корень агрегата:** `AIStudy`

**Ключ:** `aiStudyId`

**Назначение**

Управляет полным жизненным циклом одного AI-исследования.

**Внутренние сущности**

- `InferenceAttempt`;
- `AIResult`;
- `ValidationDecision`.

**Value objects**

- `ModelVersion`;
- `StudyStatus`;
- `InputReference`;
- `ConfidenceScore`;
- `ResultClassification`;
- `FailureReason`.

**Инварианты**

1. Исследование создаётся для одного DiagnosticOrder.
2. Версия модели фиксируется до запуска inference.
3. Входные данные должны пройти policy validation.
4. Завершённый inference нельзя запустить повторно в том же AIStudy.
5. Повторный анализ создаёт новый AIStudy или новую разрешённую попытку.
6. Результат модели не становится диагнозом автоматически.
7. Решение о принятии результата принимает медицинский специалист.
8. Одно решение validation не может одновременно быть accepted и rejected.
9. Технический результат и медицинское заключение принадлежат разным bounded contexts.

**Основные команды**

- `CreateAIStudy`;
- `ValidateStudyInput`;
- `StartAIStudy`;
- `CompleteAIStudy`;
- `FailAIStudy`;
- `AcceptAIResult`;
- `RejectAIResult`.

**Публикуемые события**

- `AIStudyRequested`;
- `AIStudyStarted`;
- `AIStudyCompleted`;
- `AIStudyFailed`;
- `AIResultAccepted`;
- `AIResultRejected`.

## 10. Pharmacy

### 10.1. Агрегат PharmacyStock

**Корень агрегата:** `PharmacyStock`

**Ключ:** `stockId`

Ключ может формироваться из:

```text
pharmacyId + medicationId + batchNumber
```

**Внутренние сущности**

- `StockBatch`;
- `StockMovement`.

**Value objects**

- `Quantity`;
- `BatchNumber`;
- `ExpirationDate`;
- `StockStatus`.

**Инварианты**

1. Остаток не может быть отрицательным.
2. Просроченная партия недоступна для резервирования.
3. Каждое движение запаса должно иметь основание.
4. Одно внешнее движение не учитывается повторно.
5. Зарезервированное количество не превышает доступное.
6. Выдача выполняется из разрешённой партии.
7. Изменение остатка должно сохранять историю движения.

**Основные команды**

- `ReceiveStock`;
- `ReserveStock`;
- `ReleaseStock`;
- `DispenseStock`;
- `WriteOffExpiredStock`;
- `CorrectStockBalance`.

**Публикуемые события**

- `StockReceived`;
- `StockReserved`;
- `StockReleased`;
- `StockLevelChanged`;
- `MedicationDispensed`;
- `MedicationExpired`;
- `StockCorrected`.

---

### 10.2. Агрегат MedicationReservation

**Корень агрегата:** `MedicationReservation`

**Ключ:** `reservationId`

**Назначение**

Представляет резерв препарата для назначения или заказа.

**Value objects**

- `ReservationStatus`;
- `Quantity`;
- `ReservationPeriod`;
- `MedicationReference`.

**Инварианты**

1. Резерв относится к одному назначению или заказу.
2. Количество должно быть положительным.
3. Активный резерв имеет срок действия.
4. Истёкший резерв нельзя подтвердить.
5. Один резерв может быть выдан только один раз.
6. Отмена должна освобождать запас идемпотентно.

**Основные команды**

- `CreateMedicationReservation`;
- `ConfirmMedicationReservation`;
- `CancelMedicationReservation`;
- `ExpireMedicationReservation`;
- `CompleteMedicationReservation`.

**Публикуемые события**

- `MedicationReserved`;
- `MedicationReservationConfirmed`;
- `MedicationReservationCancelled`;
- `MedicationReservationExpired`;
- `MedicationReservationCompleted`;
- `MedicationReservationFailed`.

---

### 10.3. Агрегат PharmacyOrder

**Корень агрегата:** `PharmacyOrder`

**Ключ:** `pharmacyOrderId`

**Внутренние сущности**

- `PharmacyOrderLine`;
- `PartnerStatusHistory`.

**Value objects**

- `OrderStatus`;
- `Quantity`;
- `DeliveryAddress`;
- `PartnerReference`.

**Инварианты**

1. Заказ содержит минимум одну позицию.
2. Каждая позиция имеет положительное количество.
3. Подтверждённый заказ нельзя удалить.
4. Завершённый заказ нельзя повторно отправить партнёру.
5. Внешний статус преобразуется через Anti-Corruption Layer.
6. Одно сообщение партнёра не обрабатывается повторно.
7. Отмена после выдачи невозможна.

**Основные команды**

- `CreatePharmacyOrder`;
- `SubmitPharmacyOrder`;
- `ConfirmPharmacyOrder`;
- `RejectPharmacyOrder`;
- `CompletePharmacyOrder`;
- `CancelPharmacyOrder`.

**Публикуемые события**

- `PharmacyOrderCreated`;
- `PharmacyOrderSubmitted`;
- `PharmacyOrderConfirmed`;
- `PharmacyOrderRejected`;
- `PharmacyOrderCompleted`;
- `PharmacyOrderCancelled`.

## 11. Medical Devices

### 11.1. Агрегат MedicalDevice

**Корень агрегата:** `MedicalDevice`

**Ключ:** `deviceId`

**Внутренние сущности**

- `DeviceAssignment`;
- `DeviceConfiguration`;
- `DeviceStatusHistory`.

**Value objects**

- `SerialNumber`;
- `DeviceType`;
- `DeviceStatus`;
- `FirmwareVersion`;
- `LocationReference`.

**Инварианты**

1. Серийный номер уникален в рамках производителя.
2. Устройство может иметь только одно активное назначение.
3. Неисправное устройство нельзя назначить для клинического использования.
4. Выведенное из эксплуатации устройство не принимает новые измерения.
5. Изменение статуса должно содержать основание.
6. Конфигурация должна соответствовать типу устройства.
7. Обновление от производителя проходит через адаптер внешнего протокола.

**Основные команды**

- `RegisterMedicalDevice`;
- `AssignDevice`;
- `UnassignDevice`;
- `ChangeDeviceStatus`;
- `UpdateFirmwareVersion`;
- `DecommissionDevice`.

**Публикуемые события**

- `MedicalDeviceRegistered`;
- `DeviceAssigned`;
- `DeviceUnassigned`;
- `DeviceStatusChanged`;
- `DeviceFirmwareUpdated`;
- `MedicalDeviceDecommissioned`.

**Примечание по Measurement**

Измерения не включаются в агрегат MedicalDevice как изменяемая коллекция, поскольку их объём может быть очень большим.

`Measurement` хранится как отдельная append-only запись или поток данных с ключами:

```text
measurementId
deviceId
patientId
capturedAt
measurementType
payloadReference
```

После приёма публикуется событие `DeviceMeasurementReceived`.

---

### 11.2. Агрегат MaintenanceRequest

**Корень агрегата:** `MaintenanceRequest`

**Ключ:** `maintenanceRequestId`

**Назначение**

Управляет ремонтом и техническим обслуживанием устройства.

**Внутренние сущности**

- `MaintenanceAction`;
- `FaultRecord`.

**Value objects**

- `MaintenanceStatus`;
- `FaultType`;
- `Priority`;
- `MaintenanceResult`.

**Инварианты**

1. Заявка относится к одному устройству.
2. Закрытая заявка не изменяется.
3. Критическая неисправность должна блокировать устройство.
4. Завершение требует результата обслуживания.
5. Одновременно допускается не более одной активной критической заявки для устройства.

**Основные команды**

- `CreateMaintenanceRequest`;
- `RegisterDeviceFault`;
- `StartMaintenance`;
- `CompleteMaintenance`;
- `CancelMaintenanceRequest`.

**Публикуемые события**

- `DeviceFaultDetected`;
- `MaintenanceRequested`;
- `DeviceMaintenanceStarted`;
- `DeviceMaintenanceCompleted`;
- `MaintenanceRequestCancelled`.

## 12. Corporate Resources

### 12.1. Агрегат Employee

**Корень агрегата:** `Employee`

**Ключ:** `employeeId`

**Внутренние сущности**

- `Qualification`;
- `EmployeeAssignment`.

**Value objects**

- `EmployeeStatus`;
- `EmploymentPeriod`;
- `OrganizationUnitReference`;
- `ProfessionalRole`.

**Инварианты**

1. Сотрудник имеет один активный кадровый статус.
2. Активное назначение должно находиться в периоде занятости.
3. Медицинскую роль нельзя назначить без действующей квалификации.
4. Уволенный сотрудник не получает новые назначения.
5. Изменение квалификации должно иметь подтверждающий документ.
6. Личные кадровые данные не публикуются в общие события.

**Основные команды**

- `RegisterEmployee`;
- `AssignEmployee`;
- `ChangeEmployeeAssignment`;
- `AddQualification`;
- `ExpireQualification`;
- `TerminateEmployee`.

**Публикуемые события**

- `EmployeeRegistered`;
- `EmployeeAssigned`;
- `EmployeeAssignmentChanged`;
- `QualificationUpdated`;
- `QualificationExpired`;
- `EmployeeTerminated`.

---

### 12.2. Агрегат Resource

**Корень агрегата:** `Resource`

**Ключ:** `resourceId`

**Назначение**

Представляет корпоративный материальный или инфраструктурный ресурс.

**Внутренние сущности**

- `ResourceAllocation`.

**Value objects**

- `ResourceType`;
- `ResourceStatus`;
- `LocationReference`;
- `AvailabilityPeriod`.

**Инварианты**

1. Ресурс имеет только одно текущее физическое местоположение.
2. Недоступный ресурс нельзя выделить новому потребителю.
3. Периоды allocation не должны пересекаться.
4. Списание ресурса необратимо.
5. Изменение доступности должно иметь основание.

**Основные команды**

- `RegisterResource`;
- `AllocateResource`;
- `ReleaseResource`;
- `MarkResourceUnavailable`;
- `ReturnResourceToService`;
- `DecommissionResource`.

**Публикуемые события**

- `ResourceRegistered`;
- `ResourceAllocated`;
- `ResourceReleased`;
- `ResourceAvailabilityChanged`;
- `ResourceDecommissioned`.

---

### 12.3. Агрегат PurchaseOrder

**Корень агрегата:** `PurchaseOrder`

**Ключ:** `purchaseOrderId`

**Внутренние сущности**

- `PurchaseOrderLine`;
- `ApprovalDecision`;
- `DeliveryRecord`.

**Value objects**

- `Money`;
- `PurchaseOrderStatus`;
- `SupplierReference`;
- `DeliveryTerms`.

**Инварианты**

1. Заказ содержит минимум одну позицию.
2. Количество и цена должны быть положительными.
3. Итоговая сумма равна сумме строк.
4. Заказ выше установленного лимита требует согласования.
5. Подтверждённый заказ нельзя изменить без новой версии.
6. Один факт поставки не может быть учтён повторно.
7. Завершение возможно только после приёмки всех обязательных позиций.

**Основные команды**

- `CreatePurchaseOrder`;
- `AddPurchaseOrderLine`;
- `SubmitPurchaseOrder`;
- `ApprovePurchaseOrder`;
- `RejectPurchaseOrder`;
- `RegisterDelivery`;
- `CompletePurchaseOrder`;
- `CancelPurchaseOrder`.

**Публикуемые события**

- `PurchaseOrderCreated`;
- `PurchaseOrderSubmitted`;
- `PurchaseOrderApproved`;
- `PurchaseOrderRejected`;
- `GoodsReceived`;
- `PurchaseOrderCompleted`;
- `PurchaseOrderCancelled`.

## 13. Analytical Data Products

### 13.1. Агрегат DataProduct

**Корень агрегата:** `DataProduct`

**Ключ:** `dataProductId`

**Назначение**

Описывает аналитический дата-продукт как управляемый контракт с владельцем, схемой, SLA и правилами качества.

**Внутренние сущности**

- `DataProductVersion`;
- `QualityRule`;
- `AccessPolicy`;
- `MetricDefinition`;
- `DimensionDefinition`.

**Value objects**

- `DataProductStatus`;
- `DataClassification`;
- `SLA`;
- `SchemaReference`;
- `OwnerReference`.

**Инварианты**

1. Дата-продукт должен иметь владельца.
2. Опубликованная версия неизменяема.
3. Изменение схемы создаёт новую версию.
4. Публикация невозможна без quality checks.
5. Публикация невозможна без классификации данных.
6. Чувствительные поля должны иметь явную access policy.
7. Медицинские данные запрещены по умолчанию.
8. Несовместимое изменение требует новой major-версии.
9. Deprecated-версия должна иметь срок прекращения поддержки.

**Основные команды**

- `CreateDataProduct`;
- `AddMetricDefinition`;
- `AddQualityRule`;
- `DefineAccessPolicy`;
- `PublishDataProductVersion`;
- `DeprecateDataProductVersion`;
- `RetireDataProduct`.

**Публикуемые события**

- `DataProductCreated`;
- `DataProductPublished`;
- `DataProductUpdated`;
- `DataProductDeprecated`;
- `DataProductRetired`;
- `DataQualityViolationDetected`.

---

### 13.2. Агрегат DataPublication

**Корень агрегата:** `DataPublication`

**Ключ:** `publicationId`

**Назначение**

Управляет конкретным процессом публикации версии дата-продукта.

**Внутренние сущности**

- `ValidationResult`;
- `PublicationAttempt`.

**Value objects**

- `PublicationStatus`;
- `QualityScore`;
- `StorageLocation`;
- `PublicationPeriod`.

**Инварианты**

1. Publication относится к одной версии DataProduct.
2. Публикация выполняется только после успешной проверки схемы.
3. Критическое нарушение качества блокирует публикацию.
4. Одна версия не должна быть опубликована повторно в том же окружении.
5. Публикация должна зарегистрировать metadata и lineage.
6. Отмена публикации не удаляет аудит выполнения.

**Основные команды**

- `StartDataPublication`;
- `RecordSchemaValidation`;
- `RecordQualityValidation`;
- `CompleteDataPublication`;
- `FailDataPublication`;
- `RollbackDataPublication`.

**Публикуемые события**

- `DataPublicationStarted`;
- `DataPublicationCompleted`;
- `DataPublicationFailed`;
- `DataPublicationRolledBack`;
- `DataQualityViolationDetected`.

## 14. Процессы между агрегатами

Некоторые бизнес-сценарии затрагивают несколько агрегатов и bounded contexts.

Они не объединяются в один большой агрегат. Для них используются process managers или саги.

### 14.1. Оплата медицинского счёта

```text
MedicalInvoice
    │ InvoiceIssued
    ▼
Payment Process Manager
    │ CreatePayment
    ▼
Payment
    │ PaymentCompleted
    ▼
MedicalInvoice
    │ RegisterPayment
    ▼
InvoicePaid
```

Компенсирующее действие:

- если платёж не выполнен, счёт остаётся неоплаченным;
- если ответ временно недоступен, повторная обработка выполняется по `paymentId`;
- повторное событие не приводит к повторному зачислению.

### 14.2. AI-исследование

```text
DiagnosticOrder
    │ DiagnosticStudyRequested
    ▼
AIStudy
    │ AIStudyCompleted
    ▼
DiagnosticOrder
    │ AttachDiagnosticResult
    ▼
ClinicalEncounter
```

AI Diagnostics не изменяет медицинскую карту напрямую.

### 14.3. Выдача препарата

```text
Prescription
    │ MedicationPrescribed
    ▼
MedicationReservation
    │ MedicationReserved
    ▼
PharmacyOrder / PharmacyStock
    │ MedicationDispensed
    ▼
Clinical
```

Отмена назначения должна приводить к освобождению ещё не исполненного резерва.

### 14.4. Создание кредитного договора

```text
CreditApplication
    │ CreditApplicationApproved
    ▼
Credit Agreement Process Manager
    │ CreateCreditAgreement
    ▼
CreditAgreement
    │ CreditAgreementCreated
```

Повторное событие одобрения не должно создавать второй договор.

## 15. Что не является агрегатом

Следующие элементы не являются агрегатами бизнес-доменов:

- Kafka topic;
- consumer group;
- таблица DWH;
- файл в Object Storage;
- Schema Registry subject;
- API Gateway route;
- CDC connector;
- отчёт Power BI;
- запись distributed trace.

Это технические элементы платформы.

Они могут хранить или передавать состояние агрегатов, но не определяют бизнес-инварианты.

## 16. Границы согласованности

### Строгая согласованность

Обеспечивается внутри одного агрегата:

- изменение статуса;
- проверка локальных инвариантов;
- обновление версии;
- запись события в Outbox.

### Eventual consistency

Используется между агрегатами:

- Patient Flow и Clinical;
- Clinical и AI Diagnostics;
- Clinical и Pharmacy;
- Clinical Finance и Banking & Fintech;
- Medical Devices и Clinical;
- бизнес-домены и Analytical Data Products.

### Недопустимые решения

Не допускаются:

- одна транзакция между БД нескольких доменов;
- общий агрегат Customer–Appointment–Encounter–Invoice–Payment;
- прямое обновление таблиц другого контекста;
- использование DWH как координатора бизнес-транзакций;
- размещение бизнес-инвариантов в Kafka consumer общего назначения;
- создание общего корпоративного объекта `UniversalCustomerEntity`.

## 17. Вывод

Выделенные агрегаты ограничивают область строгой согласованности и позволяют доменам изменяться независимо.

Ключевые свойства модели:

- каждый агрегат имеет один корень и глобальный идентификатор;
- бизнес-инварианты контролируются внутри bounded context;
- междоменные ссылки хранятся как идентификаторы;
- взаимодействие между агрегатами выполняется через события;
- длительные процессы координируются сагами;
- платформа и DWH не содержат доменную бизнес-логику;
- медицинские, финансовые и персональные данные остаются внутри соответствующих контекстов.
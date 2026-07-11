# Event Storming системы «Будущее 2.0»

## 1. Назначение документа

Документ описывает целевое взаимодействие bounded contexts системы «Будущее 2.0» через команды, агрегаты, доменные события, политики и process managers.

Event Storming используется для того, чтобы:

- показать основные бизнес-процессы компании;
- определить владельцев бизнес-событий;
- отделить команды от произошедших фактов;
- выявить границы bounded contexts;
- определить источники и подписчиков событий;
- исключить скрытые интеграции через DWH и Apache Camel;
- определить процессы, требующие eventual consistency;
- обозначить точки применения Saga и Process Manager.

## 2. Условные обозначения

| Элемент | Назначение |
|---|---|
| Actor | Пользователь или внешняя система, инициирующая действие |
| Command | Намерение изменить состояние системы |
| Aggregate | Граница бизнес-инвариантов и локальной транзакции |
| Domain Event | Уже произошедший бизнес-факт |
| Policy | Правило реакции на опубликованное событие |
| Process Manager | Координатор длительного междоменного процесса |
| Read Model | Проекция для чтения, поиска или аналитики |
| External System | Внешний партнёр, оборудование или legacy-система |

Общий шаблон обработки:

```text
Actor
→ Command
→ Aggregate
→ Domain Event
→ Policy / Process Manager
→ следующая Command
→ другой Aggregate
```

## 3. Общая событийная карта

```mermaid
flowchart LR
    PATIENT["Actor<br/>Пациент"]
    DOCTOR["Actor<br/>Медицинский специалист"]
    EMPLOYEE["Actor<br/>Сотрудник"]
    PHARMACY_PARTNER["External System<br/>Аптечный партнёр"]
    DEVICE_VENDOR["External System<br/>Медицинское устройство"]

    subgraph CUSTOMER["Customer & Consent"]
        C_REGISTER["Command<br/>RegisterCustomer"]
        A_CUSTOMER[["Aggregate<br/>Customer"]]
        E_CUSTOMER_REGISTERED(["Event<br/>CustomerRegistered"])

        C_GRANT_CONSENT["Command<br/>GrantConsent"]
        A_CONSENT[["Aggregate<br/>Consent"]]
        E_CONSENT_GRANTED(["Event<br/>ConsentGranted"])
        E_CONSENT_REVOKED(["Event<br/>ConsentRevoked"])
    end

    subgraph FLOW["Patient Flow"]
        C_SCHEDULE["Command<br/>ScheduleAppointment"]
        A_APPOINTMENT[["Aggregate<br/>Appointment"]]
        E_APPOINTMENT_SCHEDULED(["Event<br/>AppointmentScheduled"])
        E_PATIENT_ARRIVED(["Event<br/>PatientArrived"])

        C_START_VISIT["Command<br/>StartVisit"]
        A_VISIT[["Aggregate<br/>Visit"]]
        E_VISIT_STARTED(["Event<br/>VisitStarted"])
        E_VISIT_COMPLETED(["Event<br/>VisitCompleted"])
    end

    subgraph CLINICAL["Clinical"]
        C_START_ENCOUNTER["Command<br/>StartClinicalEncounter"]
        A_ENCOUNTER[["Aggregate<br/>ClinicalEncounter"]]
        E_ENCOUNTER_STARTED(["Event<br/>ClinicalEncounterStarted"])
        E_SERVICE_PROVIDED(["Event<br/>MedicalServiceProvided"])
        E_ENCOUNTER_COMPLETED(["Event<br/>ClinicalEncounterCompleted"])

        C_CREATE_DIAGNOSTIC["Command<br/>CreateDiagnosticOrder"]
        A_DIAGNOSTIC[["Aggregate<br/>DiagnosticOrder"]]
        E_DIAGNOSTIC_REQUESTED(["Event<br/>DiagnosticStudyRequested"])

        C_CREATE_PRESCRIPTION["Command<br/>CreatePrescription"]
        A_PRESCRIPTION[["Aggregate<br/>Prescription"]]
        E_MEDICATION_PRESCRIBED(["Event<br/>MedicationPrescribed"])
    end

    subgraph AI["AI Diagnostics"]
        P_START_AI{{"Policy<br/>Запустить AI-исследование"}}
        C_START_AI["Command<br/>StartAIStudy"]
        A_AI_STUDY[["Aggregate<br/>AIStudy"]]
        E_AI_STARTED(["Event<br/>AIStudyStarted"])
        E_AI_COMPLETED(["Event<br/>AIStudyCompleted"])
        E_AI_FAILED(["Event<br/>AIStudyFailed"])
        E_AI_ACCEPTED(["Event<br/>AIResultAccepted"])
        E_AI_REJECTED(["Event<br/>AIResultRejected"])
    end

    subgraph FINANCE["Clinical Finance"]
        P_CREATE_INVOICE{{"Policy<br/>Создать счёт"}}
        C_CREATE_INVOICE["Command<br/>CreateInvoice"]
        A_INVOICE[["Aggregate<br/>MedicalInvoice"]]
        E_INVOICE_ISSUED(["Event<br/>InvoiceIssued"])
        E_PAYMENT_REQUESTED(["Event<br/>PaymentRequested"])
        E_INVOICE_PAID(["Event<br/>InvoicePaid"])
    end

    subgraph BANKING["Banking & Fintech"]
        PM_PAYMENT{{"Process Manager<br/>Medical Payment"}}
        C_CREATE_PAYMENT["Command<br/>CreatePayment"]
        A_PAYMENT[["Aggregate<br/>Payment"]]
        E_PAYMENT_COMPLETED(["Event<br/>PaymentCompleted"])
        E_PAYMENT_FAILED(["Event<br/>PaymentFailed"])

        C_SUBMIT_CREDIT["Command<br/>SubmitCreditApplication"]
        A_CREDIT_APPLICATION[["Aggregate<br/>CreditApplication"]]
        E_CREDIT_APPROVED(["Event<br/>CreditApplicationApproved"])
        E_CREDIT_REJECTED(["Event<br/>CreditApplicationRejected"])

        PM_CREDIT{{"Process Manager<br/>Credit Agreement"}}
        C_CREATE_AGREEMENT["Command<br/>CreateCreditAgreement"]
        A_CREDIT_AGREEMENT[["Aggregate<br/>CreditAgreement"]]
        E_AGREEMENT_CREATED(["Event<br/>CreditAgreementCreated"])
        E_AGREEMENT_CLOSED(["Event<br/>CreditAgreementClosed"])
    end

    subgraph PHARMACY["Pharmacy"]
        P_RESERVE_MEDICATION{{"Policy<br/>Зарезервировать препарат"}}
        C_RESERVE_MEDICATION["Command<br/>ReserveMedication"]
        A_RESERVATION[["Aggregate<br/>MedicationReservation"]]
        E_MEDICATION_RESERVED(["Event<br/>MedicationReserved"])
        E_RESERVATION_FAILED(["Event<br/>MedicationReservationFailed"])

        A_PHARMACY_ORDER[["Aggregate<br/>PharmacyOrder"]]
        E_MEDICATION_DISPENSED(["Event<br/>MedicationDispensed"])
        E_PHARMACY_ORDER_COMPLETED(["Event<br/>PharmacyOrderCompleted"])
    end

    subgraph DEVICES["Medical Devices"]
        C_RECEIVE_MEASUREMENT["Command<br/>ReceiveMeasurement"]
        A_DEVICE[["Aggregate<br/>MedicalDevice"]]
        E_MEASUREMENT_RECEIVED(["Event<br/>DeviceMeasurementReceived"])
        E_DEVICE_FAULT(["Event<br/>DeviceFaultDetected"])
        E_MAINTENANCE_COMPLETED(["Event<br/>DeviceMaintenanceCompleted"])
    end

    subgraph RESOURCES["Corporate Resources"]
        C_ASSIGN_EMPLOYEE["Command<br/>AssignEmployee"]
        A_EMPLOYEE[["Aggregate<br/>Employee"]]
        E_EMPLOYEE_ASSIGNED(["Event<br/>EmployeeAssigned"])

        A_RESOURCE[["Aggregate<br/>Resource"]]
        E_RESOURCE_CHANGED(["Event<br/>ResourceAvailabilityChanged"])
    end

    subgraph ANALYTICS["Analytical Data Products"]
        P_BUILD_PROJECTION{{"Policy<br/>Обновить аналитическую проекцию"}}
        A_DATA_PRODUCT[["Aggregate<br/>DataProduct"]]
        E_DATA_PRODUCT_PUBLISHED(["Event<br/>DataProductPublished"])
        R_SELF_SERVICE[("Read Model<br/>Self-Service Analytics")]
    end

    PATIENT --> C_REGISTER
    C_REGISTER --> A_CUSTOMER
    A_CUSTOMER --> E_CUSTOMER_REGISTERED

    PATIENT --> C_GRANT_CONSENT
    C_GRANT_CONSENT --> A_CONSENT
    A_CONSENT --> E_CONSENT_GRANTED
    A_CONSENT --> E_CONSENT_REVOKED

    PATIENT --> C_SCHEDULE
    C_SCHEDULE --> A_APPOINTMENT
    A_APPOINTMENT --> E_APPOINTMENT_SCHEDULED
    A_APPOINTMENT --> E_PATIENT_ARRIVED

    E_PATIENT_ARRIVED --> C_START_VISIT
    C_START_VISIT --> A_VISIT
    A_VISIT --> E_VISIT_STARTED
    A_VISIT --> E_VISIT_COMPLETED

    E_VISIT_STARTED --> C_START_ENCOUNTER
    C_START_ENCOUNTER --> A_ENCOUNTER
    A_ENCOUNTER --> E_ENCOUNTER_STARTED
    A_ENCOUNTER --> E_SERVICE_PROVIDED
    A_ENCOUNTER --> E_ENCOUNTER_COMPLETED

    DOCTOR --> C_CREATE_DIAGNOSTIC
    C_CREATE_DIAGNOSTIC --> A_DIAGNOSTIC
    A_DIAGNOSTIC --> E_DIAGNOSTIC_REQUESTED

    E_DIAGNOSTIC_REQUESTED --> P_START_AI
    P_START_AI --> C_START_AI
    C_START_AI --> A_AI_STUDY
    A_AI_STUDY --> E_AI_STARTED
    A_AI_STUDY --> E_AI_COMPLETED
    A_AI_STUDY --> E_AI_FAILED
    A_AI_STUDY --> E_AI_ACCEPTED
    A_AI_STUDY --> E_AI_REJECTED

    E_AI_COMPLETED --> A_DIAGNOSTIC

    DOCTOR --> C_CREATE_PRESCRIPTION
    C_CREATE_PRESCRIPTION --> A_PRESCRIPTION
    A_PRESCRIPTION --> E_MEDICATION_PRESCRIBED

    E_MEDICATION_PRESCRIBED --> P_RESERVE_MEDICATION
    P_RESERVE_MEDICATION --> C_RESERVE_MEDICATION
    C_RESERVE_MEDICATION --> A_RESERVATION
    A_RESERVATION --> E_MEDICATION_RESERVED
    A_RESERVATION --> E_RESERVATION_FAILED

    PHARMACY_PARTNER --> A_PHARMACY_ORDER
    A_PHARMACY_ORDER --> E_MEDICATION_DISPENSED
    A_PHARMACY_ORDER --> E_PHARMACY_ORDER_COMPLETED

    E_SERVICE_PROVIDED --> P_CREATE_INVOICE
    P_CREATE_INVOICE --> C_CREATE_INVOICE
    C_CREATE_INVOICE --> A_INVOICE
    A_INVOICE --> E_INVOICE_ISSUED
    A_INVOICE --> E_PAYMENT_REQUESTED

    E_PAYMENT_REQUESTED --> PM_PAYMENT
    PM_PAYMENT --> C_CREATE_PAYMENT
    C_CREATE_PAYMENT --> A_PAYMENT
    A_PAYMENT --> E_PAYMENT_COMPLETED
    A_PAYMENT --> E_PAYMENT_FAILED

    E_PAYMENT_COMPLETED --> A_INVOICE
    A_INVOICE --> E_INVOICE_PAID

    PATIENT --> C_SUBMIT_CREDIT
    C_SUBMIT_CREDIT --> A_CREDIT_APPLICATION
    A_CREDIT_APPLICATION --> E_CREDIT_APPROVED
    A_CREDIT_APPLICATION --> E_CREDIT_REJECTED

    E_CREDIT_APPROVED --> PM_CREDIT
    PM_CREDIT --> C_CREATE_AGREEMENT
    C_CREATE_AGREEMENT --> A_CREDIT_AGREEMENT
    A_CREDIT_AGREEMENT --> E_AGREEMENT_CREATED
    A_CREDIT_AGREEMENT --> E_AGREEMENT_CLOSED

    DEVICE_VENDOR --> C_RECEIVE_MEASUREMENT
    C_RECEIVE_MEASUREMENT --> A_DEVICE
    A_DEVICE --> E_MEASUREMENT_RECEIVED
    A_DEVICE --> E_DEVICE_FAULT
    A_DEVICE --> E_MAINTENANCE_COMPLETED

    EMPLOYEE --> C_ASSIGN_EMPLOYEE
    C_ASSIGN_EMPLOYEE --> A_EMPLOYEE
    A_EMPLOYEE --> E_EMPLOYEE_ASSIGNED
    A_RESOURCE --> E_RESOURCE_CHANGED

    E_APPOINTMENT_SCHEDULED --> P_BUILD_PROJECTION
    E_VISIT_COMPLETED --> P_BUILD_PROJECTION
    E_INVOICE_PAID --> P_BUILD_PROJECTION
    E_PAYMENT_COMPLETED --> P_BUILD_PROJECTION
    E_AGREEMENT_CREATED --> P_BUILD_PROJECTION
    E_AI_COMPLETED --> P_BUILD_PROJECTION
    E_MEDICATION_DISPENSED --> P_BUILD_PROJECTION
    E_MEASUREMENT_RECEIVED --> P_BUILD_PROJECTION
    E_EMPLOYEE_ASSIGNED --> P_BUILD_PROJECTION

    P_BUILD_PROJECTION --> A_DATA_PRODUCT
    A_DATA_PRODUCT --> E_DATA_PRODUCT_PUBLISHED
    E_DATA_PRODUCT_PUBLISHED --> R_SELF_SERVICE

    classDef actor fill:#eadcf8,stroke:#5b2c6f,stroke-width:2px
    classDef command fill:#cfe2f3,stroke:#1f4e79,stroke-width:1px
    classDef aggregate fill:#fff2cc,stroke:#7f6000,stroke-width:2px
    classDef event fill:#f9cb9c,stroke:#b45f06,stroke-width:2px
    classDef policy fill:#d9d2e9,stroke:#674ea7,stroke-width:2px
    classDef readModel fill:#d9ead3,stroke:#38761d,stroke-width:2px
    classDef external fill:#eeeeee,stroke:#666666,stroke-width:2px

    class PATIENT,DOCTOR,EMPLOYEE actor
    class C_REGISTER,C_GRANT_CONSENT,C_SCHEDULE,C_START_VISIT,C_START_ENCOUNTER,C_CREATE_DIAGNOSTIC,C_CREATE_PRESCRIPTION,C_START_AI,C_CREATE_INVOICE,C_CREATE_PAYMENT,C_SUBMIT_CREDIT,C_CREATE_AGREEMENT,C_RESERVE_MEDICATION,C_RECEIVE_MEASUREMENT,C_ASSIGN_EMPLOYEE command
    class A_CUSTOMER,A_CONSENT,A_APPOINTMENT,A_VISIT,A_ENCOUNTER,A_DIAGNOSTIC,A_PRESCRIPTION,A_AI_STUDY,A_INVOICE,A_PAYMENT,A_CREDIT_APPLICATION,A_CREDIT_AGREEMENT,A_RESERVATION,A_PHARMACY_ORDER,A_DEVICE,A_EMPLOYEE,A_RESOURCE,A_DATA_PRODUCT aggregate
    class E_CUSTOMER_REGISTERED,E_CONSENT_GRANTED,E_CONSENT_REVOKED,E_APPOINTMENT_SCHEDULED,E_PATIENT_ARRIVED,E_VISIT_STARTED,E_VISIT_COMPLETED,E_ENCOUNTER_STARTED,E_SERVICE_PROVIDED,E_ENCOUNTER_COMPLETED,E_DIAGNOSTIC_REQUESTED,E_MEDICATION_PRESCRIBED,E_AI_STARTED,E_AI_COMPLETED,E_AI_FAILED,E_AI_ACCEPTED,E_AI_REJECTED,E_INVOICE_ISSUED,E_PAYMENT_REQUESTED,E_INVOICE_PAID,E_PAYMENT_COMPLETED,E_PAYMENT_FAILED,E_CREDIT_APPROVED,E_CREDIT_REJECTED,E_AGREEMENT_CREATED,E_AGREEMENT_CLOSED,E_MEDICATION_RESERVED,E_RESERVATION_FAILED,E_MEDICATION_DISPENSED,E_PHARMACY_ORDER_COMPLETED,E_MEASUREMENT_RECEIVED,E_DEVICE_FAULT,E_MAINTENANCE_COMPLETED,E_EMPLOYEE_ASSIGNED,E_RESOURCE_CHANGED,E_DATA_PRODUCT_PUBLISHED event
    class P_START_AI,P_CREATE_INVOICE,P_RESERVE_MEDICATION,PM_PAYMENT,PM_CREDIT,P_BUILD_PROJECTION policy
    class R_SELF_SERVICE readModel
    class PHARMACY_PARTNER,DEVICE_VENDOR external
```

## 4. Источники и подписчики ключевых событий

| Событие | Контекст-источник | Основные подписчики | Реакция подписчика |
|---|---|---|---|
| `CustomerRegistered` | Customer & Consent | Patient Flow, Clinical, Banking & Fintech | Создание локальной проекции клиента |
| `ConsentGranted` | Customer & Consent | Clinical, AI Diagnostics, Pharmacy | Разрешение обработки в заданной цели |
| `ConsentRevoked` | Customer & Consent | Clinical, AI Diagnostics, Pharmacy | Остановка запрещённой обработки |
| `AppointmentScheduled` | Patient Flow | Clinical, Corporate Resources, Analytics | Подготовка приёма и обновление проекций |
| `AppointmentCancelled` | Patient Flow | Clinical, Corporate Resources, Analytics | Освобождение ресурсов и отмена подготовки |
| `PatientArrived` | Patient Flow | Clinical | Подготовка к началу клинического приёма |
| `VisitStarted` | Patient Flow | Clinical | Создание или активация Clinical Encounter |
| `VisitCompleted` | Patient Flow | Clinical Finance, Analytics | Завершение потока посещения и расчёт метрик |
| `MedicalServiceProvided` | Clinical | Clinical Finance | Добавление тарифицируемой услуги в счёт |
| `DiagnosticStudyRequested` | Clinical | AI Diagnostics, Medical Devices | Запуск исследования |
| `MedicationPrescribed` | Clinical | Pharmacy | Резервирование препарата |
| `AIStudyCompleted` | AI Diagnostics | Clinical, Analytics | Добавление результата и обновление метрик |
| `AIStudyFailed` | AI Diagnostics | Clinical, SRE | Ошибка исследования и решение о повторе |
| `InvoiceIssued` | Clinical Finance | Banking & Fintech, Analytics | Подготовка оплаты и обновление витрины |
| `PaymentRequested` | Clinical Finance | Banking & Fintech | Создание платёжной операции |
| `PaymentCompleted` | Banking & Fintech | Clinical Finance, Analytics | Закрытие счёта и обновление финансовых метрик |
| `PaymentFailed` | Banking & Fintech | Clinical Finance | Повторная попытка или регистрация долга |
| `CreditApplicationApproved` | Banking & Fintech | Credit Agreement Process Manager | Создание кредитного договора |
| `CreditAgreementCreated` | Banking & Fintech | Analytics | Обновление кредитного портфеля |
| `MedicationReserved` | Pharmacy | Clinical | Подтверждение наличия препарата |
| `MedicationReservationFailed` | Pharmacy | Clinical | Выбор альтернативы или уведомление врача |
| `MedicationDispensed` | Pharmacy | Clinical, Analytics | Регистрация выдачи и обновление статистики |
| `DeviceMeasurementReceived` | Medical Devices | Clinical, Analytics | Добавление измерения и технических метрик |
| `DeviceFaultDetected` | Medical Devices | Clinical, Corporate Resources | Запрет использования и запуск обслуживания |
| `EmployeeAssigned` | Corporate Resources | Patient Flow, Clinical | Обновление доступности специалиста |
| `ResourceAvailabilityChanged` | Corporate Resources | Patient Flow, Clinical | Пересчёт доступных слотов и ресурсов |
| `DataProductPublished` | Analytical Data Products | Self-Service Portal, Power BI | Публикация новой версии аналитики |

## 5. Сценарий регистрации и посещения пациента

```mermaid
flowchart LR
    U["Actor<br/>Пациент"]
    C1["Command<br/>RegisterCustomer"]
    A1[["Customer"]]
    E1(["CustomerRegistered"])

    C2["Command<br/>ScheduleAppointment"]
    A2[["Appointment"]]
    E2(["AppointmentScheduled"])

    C3["Command<br/>MarkPatientArrived"]
    E3(["PatientArrived"])

    P1{{"Policy<br/>Создать Visit"}}
    C4["Command<br/>RegisterVisit"]
    A3[["Visit"]]
    E4(["VisitRegistered"])

    C5["Command<br/>StartVisit"]
    E5(["VisitStarted"])

    P2{{"Policy<br/>Начать клинический приём"}}
    C6["Command<br/>StartClinicalEncounter"]
    A4[["ClinicalEncounter"]]
    E6(["ClinicalEncounterStarted"])

    C7["Command<br/>CompleteClinicalEncounter"]
    E7(["ClinicalEncounterCompleted"])

    C8["Command<br/>CompleteVisit"]
    E8(["VisitCompleted"])

    U --> C1 --> A1 --> E1
    E1 --> C2 --> A2 --> E2
    U --> C3 --> A2 --> E3
    E3 --> P1 --> C4 --> A3 --> E4
    E4 --> C5 --> A3 --> E5
    E5 --> P2 --> C6 --> A4 --> E6
    E6 --> C7 --> A4 --> E7
    E7 --> C8 --> A3 --> E8

    classDef actor fill:#eadcf8,stroke:#5b2c6f
    classDef command fill:#cfe2f3,stroke:#1f4e79
    classDef aggregate fill:#fff2cc,stroke:#7f6000,stroke-width:2px
    classDef event fill:#f9cb9c,stroke:#b45f06,stroke-width:2px
    classDef policy fill:#d9d2e9,stroke:#674ea7

    class U actor
    class C1,C2,C3,C4,C5,C6,C7,C8 command
    class A1,A2,A3,A4 aggregate
    class E1,E2,E3,E4,E5,E6,E7,E8 event
    class P1,P2 policy
```

### Особенности процесса

- Customer & Consent владеет профилем клиента.
- Patient Flow владеет записью и фактом посещения.
- Clinical владеет медицинским приёмом.
- Clinical не изменяет Appointment или Visit напрямую.
- Связь между контекстами выполняется через идентификаторы и события.
- Клиническая информация не возвращается в Patient Flow.

## 6. Сценарий AI-исследования

```mermaid
flowchart LR
    D["Actor<br/>Врач"]
    C1["Command<br/>CreateDiagnosticOrder"]
    A1[["DiagnosticOrder"]]
    E1(["DiagnosticStudyRequested"])

    P1{{"Policy<br/>Проверить согласие"}}
    R1[("Read Model<br/>Consent Projection")]

    C2["Command<br/>CreateAIStudy"]
    A2[["AIStudy"]]
    E2(["AIStudyStarted"])

    C3["Command<br/>CompleteAIStudy"]
    E3(["AIStudyCompleted"])

    C4["Command<br/>FailAIStudy"]
    E4(["AIStudyFailed"])

    P2{{"Policy<br/>Передать результат в Clinical"}}
    C5["Command<br/>AttachDiagnosticResult"]
    A3[["DiagnosticOrder"]]
    E5(["DiagnosticResultAttached"])

    D --> C1 --> A1 --> E1
    E1 --> P1
    R1 --> P1
    P1 --> C2 --> A2 --> E2
    E2 --> C3 --> A2 --> E3
    E2 --> C4 --> A2 --> E4
    E3 --> P2 --> C5 --> A3 --> E5

    classDef actor fill:#eadcf8,stroke:#5b2c6f
    classDef command fill:#cfe2f3,stroke:#1f4e79
    classDef aggregate fill:#fff2cc,stroke:#7f6000,stroke-width:2px
    classDef event fill:#f9cb9c,stroke:#b45f06,stroke-width:2px
    classDef policy fill:#d9d2e9,stroke:#674ea7
    classDef readModel fill:#d9ead3,stroke:#38761d

    class D actor
    class C1,C2,C3,C4,C5 command
    class A1,A2,A3 aggregate
    class E1,E2,E3,E4,E5 event
    class P1,P2 policy
    class R1 readModel
```

### Правила процесса

1. Clinical создаёт направление.
2. AI Diagnostics проверяет наличие разрешённого основания.
3. Версия AI-модели фиксируется до запуска.
4. AI Diagnostics публикует технический результат.
5. Clinical принимает решение о медицинском использовании результата.
6. AI-результат не становится диагнозом автоматически.
7. В аналитику передаются только обезличенные метрики выполнения модели.

## 7. Сценарий оплаты медицинской услуги

```mermaid
flowchart LR
    E1(["MedicalServiceProvided"])
    P1{{"Policy<br/>Сформировать счёт"}}

    C1["Command<br/>CreateInvoice"]
    A1[["MedicalInvoice"]]
    E2(["InvoiceIssued"])

    C2["Command<br/>RequestPayment"]
    E3(["PaymentRequested"])

    PM{{"Process Manager<br/>Medical Payment"}}

    C3["Command<br/>CreatePayment"]
    A2[["Payment"]]
    E4(["PaymentCompleted"])
    E5(["PaymentFailed"])

    C4["Command<br/>RegisterPayment"]
    E6(["InvoicePaid"])

    C5["Command<br/>RegisterDebt"]
    E7(["DebtRegistered"])

    E1 --> P1 --> C1 --> A1 --> E2
    E2 --> C2 --> A1 --> E3
    E3 --> PM --> C3 --> A2
    A2 --> E4
    A2 --> E5
    E4 --> PM --> C4 --> A1 --> E6
    E5 --> PM --> C5 --> A1 --> E7

    classDef command fill:#cfe2f3,stroke:#1f4e79
    classDef aggregate fill:#fff2cc,stroke:#7f6000,stroke-width:2px
    classDef event fill:#f9cb9c,stroke:#b45f06,stroke-width:2px
    classDef policy fill:#d9d2e9,stroke:#674ea7

    class C1,C2,C3,C4,C5 command
    class A1,A2 aggregate
    class E1,E2,E3,E4,E5,E6,E7 event
    class P1,PM policy
```

### Состояния процесса

```text
NEW
→ INVOICE_CREATED
→ PAYMENT_REQUESTED
→ PAYMENT_IN_PROGRESS
→ COMPLETED
```

Альтернативный путь:

```text
PAYMENT_IN_PROGRESS
→ PAYMENT_FAILED
→ RETRY_SCHEDULED
```

или:

```text
PAYMENT_FAILED
→ DEBT_REGISTERED
```

### Компенсации

- при ошибке платежа счёт не переводится в статус `PAID`;
- повторное `PaymentCompleted` не должно повторно зачислять оплату;
- каждый запрос содержит `idempotencyKey`;
- Process Manager хранит текущее состояние процесса;
- после технического сбоя процесс продолжается с последнего подтверждённого шага.

## 8. Сценарий назначения и выдачи препарата

```mermaid
flowchart LR
    D["Actor<br/>Врач"]

    C1["Command<br/>CreatePrescription"]
    A1[["Prescription"]]
    E1(["MedicationPrescribed"])

    P1{{"Policy<br/>Зарезервировать препарат"}}
    C2["Command<br/>ReserveMedication"]
    A2[["MedicationReservation"]]
    E2(["MedicationReserved"])
    E3(["MedicationReservationFailed"])

    C3["Command<br/>CreatePharmacyOrder"]
    A3[["PharmacyOrder"]]
    E4(["PharmacyOrderConfirmed"])

    C4["Command<br/>DispenseMedication"]
    A4[["PharmacyStock"]]
    E5(["MedicationDispensed"])
    E6(["StockLevelChanged"])

    D --> C1 --> A1 --> E1
    E1 --> P1 --> C2 --> A2
    A2 --> E2
    A2 --> E3
    E2 --> C3 --> A3 --> E4
    E4 --> C4 --> A4
    A4 --> E5
    A4 --> E6

    classDef actor fill:#eadcf8,stroke:#5b2c6f
    classDef command fill:#cfe2f3,stroke:#1f4e79
    classDef aggregate fill:#fff2cc,stroke:#7f6000,stroke-width:2px
    classDef event fill:#f9cb9c,stroke:#b45f06,stroke-width:2px
    classDef policy fill:#d9d2e9,stroke:#674ea7

    class D actor
    class C1,C2,C3,C4 command
    class A1,A2,A3,A4 aggregate
    class E1,E2,E3,E4,E5,E6 event
    class P1 policy
```

### Интеграция с внешней аптекой

```text
PharmacyOrder
→ Anti-Corruption Layer
→ внешний API аптечного партнёра
→ внешний статус
→ Anti-Corruption Layer
→ внутреннее событие PharmacyOrderConfirmed
```

Внешние статусы партнёра не используются напрямую внутри доменной модели.

Например:

```text
PARTNER_STATUS_17
→ CONFIRMED
```

## 9. Сценарий кредитования

```mermaid
flowchart LR
    U["Actor<br/>Клиент"]

    C1["Command<br/>SubmitCreditApplication"]
    A1[["CreditApplication"]]
    E1(["CreditApplicationSubmitted"])

    P1{{"Policy<br/>Выполнить оценку"}}
    C2["Command<br/>RecordCreditAssessment"]
    E2(["CreditApplicationApproved"])
    E3(["CreditApplicationRejected"])

    PM{{"Process Manager<br/>Credit Agreement"}}

    C3["Command<br/>CreateCreditAgreement"]
    A2[["CreditAgreement"]]
    E4(["CreditAgreementCreated"])

    C4["Command<br/>RegisterCreditPayment"]
    E5(["CreditPaymentReceived"])

    C5["Command<br/>CloseCreditAgreement"]
    E6(["CreditAgreementClosed"])

    U --> C1 --> A1 --> E1
    E1 --> P1 --> C2 --> A1
    A1 --> E2
    A1 --> E3
    E2 --> PM --> C3 --> A2 --> E4
    E4 --> C4 --> A2 --> E5
    E5 --> C5 --> A2 --> E6

    classDef actor fill:#eadcf8,stroke:#5b2c6f
    classDef command fill:#cfe2f3,stroke:#1f4e79
    classDef aggregate fill:#fff2cc,stroke:#7f6000,stroke-width:2px
    classDef event fill:#f9cb9c,stroke:#b45f06,stroke-width:2px
    classDef policy fill:#d9d2e9,stroke:#674ea7

    class U actor
    class C1,C2,C3,C4,C5 command
    class A1,A2 aggregate
    class E1,E2,E3,E4,E5,E6 event
    class P1,PM policy
```

### Инварианты

- договор создаётся только по действующему одобрению;
- повторное событие одобрения не создаёт второй договор;
- `creditApplicationId` используется как idempotency key;
- договор закрывается только при нулевой задолженности;
- аналитический контур не управляет кредитным состоянием.

## 10. Сценарий работы медицинского оборудования

```mermaid
flowchart LR
    DEVICE["External System<br/>Medical Device"]

    C1["Command<br/>ReceiveMeasurement"]
    P1{{"Policy<br/>Проверить устройство и формат"}}
    R1[("Read Model<br/>Device Registry")]

    E1(["DeviceMeasurementReceived"])

    P2{{"Policy<br/>Передать измерение в Clinical"}}
    C2["Command<br/>AttachMeasurement"]
    A1[["DiagnosticOrder"]]
    E2(["DiagnosticResultAttached"])

    E3(["DeviceFaultDetected"])
    P3{{"Policy<br/>Заблокировать устройство"}}
    C3["Command<br/>ChangeDeviceStatus"]
    A2[["MedicalDevice"]]
    E4(["DeviceStatusChanged"])

    C4["Command<br/>CreateMaintenanceRequest"]
    A3[["MaintenanceRequest"]]
    E5(["MaintenanceRequested"])

    C5["Command<br/>CompleteMaintenance"]
    E6(["DeviceMaintenanceCompleted"])

    DEVICE --> C1 --> P1
    R1 --> P1
    P1 --> E1
    E1 --> P2 --> C2 --> A1 --> E2

    DEVICE --> E3
    E3 --> P3 --> C3 --> A2 --> E4
    E4 --> C4 --> A3 --> E5
    E5 --> C5 --> A3 --> E6

    classDef external fill:#eeeeee,stroke:#666666
    classDef command fill:#cfe2f3,stroke:#1f4e79
    classDef aggregate fill:#fff2cc,stroke:#7f6000,stroke-width:2px
    classDef event fill:#f9cb9c,stroke:#b45f06,stroke-width:2px
    classDef policy fill:#d9d2e9,stroke:#674ea7
    classDef readModel fill:#d9ead3,stroke:#38761d

    class DEVICE external
    class C1,C2,C3,C4,C5 command
    class A1,A2,A3 aggregate
    class E1,E2,E3,E4,E5,E6 event
    class P1,P2,P3 policy
    class R1 readModel
```

### Особенности потока

- устройство не взаимодействует с Clinical напрямую;
- внешний протокол преобразуется адаптером Medical Devices;
- большие измерения хранятся отдельно;
- событие содержит защищённую ссылку на payload;
- в аналитический контур передаются только технические и обезличенные показатели;
- критическая неисправность приводит к блокировке устройства.

## 11. Проекции и модели чтения

События используются не только для запуска команд, но и для формирования read models.

### 11.1. Patient Timeline Projection

Источники:

```text
AppointmentScheduled
PatientArrived
VisitStarted
VisitCompleted
```

Использование:

- отображение статуса посещения;
- операционная панель клиники;
- контроль очереди;
- расчёт времени ожидания.

### 11.2. Medical Payment Projection

Источники:

```text
InvoiceIssued
PaymentRequested
PaymentCompleted
PaymentFailed
InvoicePaid
DebtRegistered
```

Использование:

- статус оплаты;
- задолженность;
- сверка счетов;
- финансовая отчётность.

### 11.3. AI Model Performance Projection

Источники:

```text
AIStudyStarted
AIStudyCompleted
AIStudyFailed
AIResultAccepted
AIResultRejected
```

Использование:

- время выполнения модели;
- доля ошибок;
- acceptance rate;
- сравнение версий;
- контроль деградации модели.

Проекция не содержит идентификатор пациента и медицинский результат.

### 11.4. Pharmacy Availability Projection

Источники:

```text
StockLevelChanged
MedicationReserved
MedicationReservationExpired
MedicationDispensed
```

Использование:

- доступный остаток;
- количество резервов;
- скорость выдачи;
- планирование поставок.

### 11.5. Device Reliability Projection

Источники:

```text
DeviceMeasurementReceived
DeviceFaultDetected
DeviceStatusChanged
DeviceMaintenanceCompleted
```

Использование:

- доступность оборудования;
- частота неисправностей;
- latency поступления измерений;
- планирование обслуживания.

## 12. Policies и Process Managers

### 12.1. Policy

Policy — простое правило реакции на событие.

Пример:

```text
Когда произошло MedicalServiceProvided,
создать или дополнить MedicalInvoice.
```

Policy не должна содержать сложное длительное состояние.

### 12.2. Process Manager

Process Manager используется, если процесс:

- длится продолжительное время;
- включает несколько bounded contexts;
- имеет несколько возможных исходов;
- требует retry;
- требует компенсации;
- должен помнить текущий этап.

### 12.3. Medical Payment Process Manager

Состояния:

```text
NEW
INVOICE_RECEIVED
PAYMENT_REQUESTED
PAYMENT_IN_PROGRESS
PAYMENT_COMPLETED
PAYMENT_FAILED
DEBT_REGISTERED
COMPLETED
```

Корреляционный ключ:

```text
invoiceId
```

### 12.4. AI Study Process Manager

Состояния:

```text
REQUEST_RECEIVED
CONSENT_VALIDATED
STUDY_STARTED
STUDY_COMPLETED
RESULT_ATTACHED
FAILED
```

Корреляционный ключ:

```text
diagnosticOrderId
```

### 12.5. Medication Fulfilment Process Manager

Состояния:

```text
PRESCRIPTION_RECEIVED
RESERVATION_REQUESTED
RESERVED
ORDER_CONFIRMED
DISPENSED
FAILED
CANCELLED
```

Корреляционный ключ:

```text
prescriptionId
```

### 12.6. Credit Agreement Process Manager

Состояния:

```text
APPLICATION_APPROVED
AGREEMENT_CREATION_REQUESTED
AGREEMENT_CREATED
ACTIVATED
FAILED
```

Корреляционный ключ:

```text
creditApplicationId
```

## 13. Eventual consistency

Между bounded contexts используется eventual consistency.

Пример:

```text
PaymentCompleted опубликовано
→ Clinical Finance получает событие
→ MedicalInvoice переводится в PAID
→ публикуется InvoicePaid
```

Между публикацией `PaymentCompleted` и изменением состояния счёта существует небольшая задержка.

Это допустимо, потому что:

- платёж уже зафиксирован в Banking & Fintech;
- событие не теряется;
- consumer может повторить обработку;
- состояние процесса наблюдаемо;
- пользователь может видеть промежуточный статус `PAYMENT_PROCESSING`.

## 14. Надёжность событийных потоков

### 14.1. Transactional Outbox

```text
Локальная транзакция:
1. изменить агрегат;
2. сохранить Outbox event;
3. зафиксировать транзакцию.
```

Отдельный publisher отправляет событие в Kafka.

### 14.2. Идемпотентность

Consumer проверяет:

```text
eventId
aggregateVersion
business idempotency key
```

Повторная доставка не должна повторно:

- списывать деньги;
- создавать договор;
- формировать второй счёт;
- резервировать препарат;
- завершать исследование;
- добавлять измерение.

### 14.3. Порядок событий

Порядок гарантируется только внутри одного partition.

Основной partition key:

```text
aggregateId
```

Примеры:

```text
appointmentId
invoiceId
paymentId
creditAgreementId
aiStudyId
deviceId
```

### 14.4. Retry и DLQ

```text
main topic
→ retry topic
→ delayed retry
→ DLQ
```

В DLQ направляются только события, которые не удалось обработать после допустимого количества повторов.

## 15. Границы чувствительных данных

Event Storming показывает бизнес-факты, но не означает, что все payload доступны всем доменам.

### Clinical

За пределы контекста не передаются:

- медицинская карта;
- диагноз;
- текст заключения;
- результаты анализов;
- медицинские изображения.

### AI Diagnostics

В аналитический контур не передаются:

- `patientId`;
- исходное изображение;
- медицинский результат;
- комментарий врача.

### Customer & Consent

В общие события не включаются:

- ФИО;
- телефон;
- адрес;
- паспортные данные.

### Banking & Fintech

В события не включаются:

- номер карты;
- CVV;
- секреты платёжных систем;
- токены;
- приватные ключи.

## 16. Отличие целевой схемы от Camel и DWH

### Текущий подход

```text
Система
→ Apache Camel
→ преобразование
→ DWH
→ процедура или таблица
→ другая система
```

Недостатки:

- центральная точка интеграционной логики;
- зависимость от общей модели данных;
- сложность определения владельца;
- изменение одного маршрута влияет на несколько систем;
- DWH участвует в операционных процессах;
- интеграции сложно масштабировать независимо;
- бизнес-события скрыты внутри технических маршрутов и SQL.

### Целевой подход

```text
Bounded Context
→ Domain Event
→ Event Platform
→ независимые subscribers
```

Преимущества:

- событие публикует домен — источник истины;
- каждый consumer развивается независимо;
- добавление нового consumer не требует изменения producer;
- DWH не участвует в бизнес-транзакции;
- Kafka не содержит централизованную бизнес-логику;
- события имеют явную семантику и версию;
- аналитика получает данные напрямую из разрешённых событий.

## 17. Правила целевой событийной модели

1. Событие публикуется только контекстом-владельцем.
2. Событие описывает бизнес-факт, а не изменение таблицы.
3. Название события формулируется в прошедшем времени.
4. Producer не знает всех consumers.
5. Consumer не читает БД producer.
6. Событие содержит минимальный контракт.
7. Каждое событие имеет версию.
8. Доставка проектируется как `at-least-once`.
9. Consumers обязаны быть идемпотентными.
10. Длительные процессы координируются Process Manager.
11. Platform Team не владеет бизнес-семантикой.
12. Аналитика не является источником истины для операционных сущностей.
13. Медицинские данные запрещены к публикации по умолчанию.
14. Новые интеграции не создаются через Camel и DWH.

## 18. Вывод

Event Storming показывает, что основные бизнес-процессы компании проходят через несколько bounded contexts, но не требуют общей базы данных или распределённой транзакции.

Целевая событийная модель позволяет:

- закрепить источник каждого бизнес-факта;
- определить явных подписчиков;
- исключить прямые зависимости между базами данных;
- изолировать клинические, финансовые и персональные данные;
- независимо масштабировать домены;
- подключать новые направления без изменения существующих producers;
- создавать аналитические проекции в near-real-time;
- заменить скрытые маршруты Camel и DWH явными доменными событиями.
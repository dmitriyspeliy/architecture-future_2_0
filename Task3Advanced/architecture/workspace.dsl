workspace "Будущее 2.0 — целевая архитектура" "Целевая архитектура компании на горизонте трёх лет." {

    model {
        // Пользователи

        businessUser = person "Бизнес-пользователь" {
            description "Изучает доступные данные, строит и сохраняет отчёты в пределах выданных прав."
            tags "BusinessUser"
        }

        dataSteward = person "Data Steward" {
            description "Управляет описанием, качеством, классификацией и доступностью дата-продуктов."
            tags "DataSteward"
        }

        platformEngineer = person "Инженер платформы" {
            description "Эксплуатирует событийную, аналитическую и observability-платформы."
            tags "PlatformUser"
        }

        // Внешние системы и новые источники

        pharmacyPartner = softwareSystem "Фармацевтические партнёры" {
            description "Передают справочники, остатки, заказы, поставки и финансовые данные."
            tags "External"
        }

        medicalDeviceFleet = softwareSystem "Медицинское оборудование" {
            description "Передаёт телеметрию, измерения и технические события оборудования."
            tags "External"
        }

        regulator = softwareSystem "Регуляторы" {
            description "Получают обязательную банковскую, финансовую и операционную отчётность."
            tags "External"
        }

        // Legacy-контур

        legacyDwh = softwareSystem "Legacy DWH" {
            description "Microsoft SQL Server 2008. Временно остаётся источником данных и скрытой бизнес-логики."
            tags "Legacy"
        }

        legacyCamel = softwareSystem "Legacy ESB" {
            description "Apache Camel. Используется только как временный мост совместимости."
            tags "Legacy"
        }

        legacyPowerBuilder = softwareSystem "Legacy PowerBuilder" {
            description "Старый интерфейс операторов. Выводится из эксплуатации после переноса функций."
            tags "Legacy"
        }

        // Основная целевая платформа

        futurePlatform = softwareSystem "Платформа «Будущее 2.0»" {
            description "Облачная доменная, событийная и аналитическая платформа компании."

            group "Доступ и сквозная безопасность" {
                apiGateway = container "API Gateway" {
                    description "Единая точка входа для внутренних, клиентских и партнёрских API."
                    technology "Managed API Gateway / Kubernetes Ingress"
                    tags "Access"
                }

                identityProvider = container "Identity Provider" {
                    description "OAuth 2.0, OpenID Connect, MFA, федерация, RBAC и сервисные идентичности."
                    technology "OIDC / OAuth 2.0"
                    tags "Security"
                }

                operationsSecurity = container "Observability & Security Platform" {
                    description "Логи, метрики, трассировка, аудит, SIEM, KMS, secrets и контроль политик."
                    technology "OpenTelemetry, Prometheus, SIEM, KMS"
                    tags "Security"
                }
            }

            group "Региональная доменная ячейка — реплицируется в новых регионах" {
                customerDomain = container "Customer & Consent Domain" {
                    description "Профиль клиента, идентификаторы, контакты и согласия. Владеет собственной операционной моделью."
                    technology "Domain services + operational database"
                    tags "Domain"
                }

                patientFlowDomain = container "Patient Flow Domain" {
                    description "Запись, расписания, посещения, очереди и административные статусы пациента."
                    technology "Domain services + operational database"
                    tags "Domain"
                }

                clinicalDomain = container "Clinical Domain" {
                    description "Медицинские карты, история болезни, исследования и снимки в изолированном защищённом контуре."
                    technology "Clinical services + protected storage"
                    tags "Domain" "Sensitive"
                }

                clinicalFinanceDomain = container "Clinical Finance Domain" {
                    description "Счета клиник, оплаты услуг, договоры, взаиморасчёты и задолженность."
                    technology "Domain services + operational database"
                    tags "Domain"
                }

                bankingDomain = container "Banking & Fintech Domain" {
                    description "Банковские продукты, кредиты, счета, платежи, транзакции и обязательная отчётность."
                    technology "Java, Go, domain databases"
                    tags "Domain" "Sensitive"
                }

                aiDomain = container "AI & ML Domain" {
                    description "Inference, model registry, управление версиями и мониторинг качества AI-моделей."
                    technology "Python, ML platform"
                    tags "Domain"
                }

                pharmacyDomain = container "Pharmacy Partner Domain" {
                    description "Препараты, остатки, заказы, поставки и расчёты с фармацевтическими партнёрами."
                    technology "Domain services + operational database"
                    tags "Domain"
                }

                deviceDomain = container "Medical Device Domain" {
                    description "Регистрация устройств, телеметрия, техническое состояние и обслуживание оборудования."
                    technology "IoT services + time-series storage"
                    tags "Domain"
                }

                corporateDomain = container "Corporate Resources Domain" {
                    description "Персонал, инвентаризация, оборудование, закупки и корпоративные показатели."
                    technology "Domain services + operational database"
                    tags "Domain"
                }
            }

            group "Интеграционная и событийная платформа" {
                b2bGateway = container "B2B Integration Layer" {
                    description "mTLS, партнёрские ключи, квоты, валидация и преобразование внешних контрактов."
                    technology "API Management, mTLS"
                    tags "Integration"
                }

                eventPlatform = container "Event Streaming Platform" {
                    description "Доменные события, near-real-time потоки, retry, DLQ, replay и контроль consumer lag."
                    technology "Apache Kafka compatible platform"
                    tags "Integration"
                }

                schemaRegistry = container "Schema Registry" {
                    description "Версионирование событийных контрактов и проверка обратной совместимости."
                    technology "Avro, Protobuf, JSON Schema"
                    tags "Integration"
                }

                compatibilityLayer = container "Legacy Compatibility Layer" {
                    description "CDC и антикоррупционные адаптеры для временной интеграции DWH, Camel и PowerBuilder."
                    technology "Debezium, adapters, anti-corruption layer"
                    tags "Integration" "LegacyBridge"
                }
            }

            group "Платформа данных и аналитики" {
                dataProcessing = container "Data Processing & Governance Platform" {
                    description "Приём, проверка, очистка, потоковая и batch-обработка разрешённых аналитических данных."
                    technology "Flink, Spark, dbt, Airflow"

                    tags "DataPlatform"

                    ingestionApi = component "Ingestion API" {
                        description "Принимает разрешённые наборы данных и инициирует ingestion-процессы."
                        technology "REST / gRPC"
                        tags "DataComponent"
                    }

                    cdcIngestion = component "CDC Ingestion Adapter" {
                        description "Получает изменения из legacy-систем на переходном этапе."
                        technology "Debezium / CDC"
                        tags "DataComponent" "LegacyBridge"
                    }

                    eventConsumer = component "Domain Event Consumer" {
                        description "Читает события доменов из событийной платформы."
                        technology "Kafka consumer"
                        tags "DataComponent"
                    }

                    contractValidator = component "Contract Validator" {
                        description "Проверяет схему, версию, обязательные поля и совместимость входных данных."
                        technology "Schema Registry client"
                        tags "DataComponent"
                    }

                    policyEnforcement = component "Data Policy Enforcement" {
                        description "Применяет классификацию, региональные ограничения, маскирование и запреты на ingestion."
                        technology "Policy engine"
                        tags "DataComponent" "Security"
                    }

                    streamProcessor = component "Stream Processor" {
                        description "Выполняет оконные вычисления, дедупликацию и near-real-time агрегации."
                        technology "Apache Flink"
                        tags "DataComponent"
                    }

                    batchOrchestrator = component "Batch Orchestrator" {
                        description "Управляет расписаниями, зависимостями, retry, backfill и SLA batch-процессов."
                        technology "Apache Airflow"
                        tags "DataComponent"
                    }

                    transformationEngine = component "Transformation Engine" {
                        description "Строит очищенные модели и доменные аналитические дата-продукты."
                        technology "Spark / dbt"
                        tags "DataComponent"
                    }

                    dataQuality = component "Data Quality Engine" {
                        description "Проверяет полноту, свежесть, уникальность, допустимые значения и reconciliation."
                        technology "Data quality rules"
                        tags "DataComponent"
                    }

                    lakehouseWriter = component "Lakehouse Writer" {
                        description "Записывает данные в Raw, Validated, Curated и Data Product зоны."
                        technology "Apache Iceberg / Parquet"
                        tags "DataComponent"
                    }

                    metadataPublisher = component "Metadata Publisher" {
                        description "Публикует схемы, владельцев, quality score, lineage и SLA."
                        technology "Metadata API"
                        tags "DataComponent"
                    }

                    auditEmitter = component "Audit Event Emitter" {
                        description "Публикует сведения о загрузках, отказах политики и доступе к данным."
                        technology "Audit events"
                        tags "DataComponent" "Security"
                    }
                }

                lakehouse = container "Lakehouse Storage" {
                    description "Региональное аналитическое хранилище с Raw, Validated, Curated и Data Product зонами."
                    technology "Object Storage, Iceberg, Parquet"
                    tags "DataPlatform" "DataStore"
                }

                dataCatalog = container "Data Catalog & Lineage" {
                    description "Каталог дата-продуктов, владельцы, бизнес-глоссарий, lineage, SLA и качество."
                    technology "Data Catalog"
                    tags "DataPlatform"
                }

                querySemantic = container "Query Engine & Semantic Layer" {
                    description "SQL-доступ к Lakehouse и единые определения управляемых бизнес-метрик."
                    technology "Trino + Semantic Layer"
                    tags "DataPlatform"
                }

                selfServicePortal = container "Self-Service Data Portal" {
                    description "Поиск данных, запрос доступа, конструктор отчётов и сохранение пользовательских представлений."
                    technology "Web application"
                    tags "Portal"

                    portalWeb = component "Portal Web UI" {
                        description "Пользовательский интерфейс поиска данных и построения отчётов."
                        technology "SPA"
                        tags "PortalComponent"
                    }

                    authenticationAdapter = component "Authentication Adapter" {
                        description "Авторизует пользователя и получает его роли и атрибуты."
                        technology "OIDC client"
                        tags "PortalComponent" "Security"
                    }

                    catalogSearch = component "Catalog Search" {
                        description "Ищет доступные дата-продукты, метрики, владельцев и документацию."
                        technology "Catalog API client"
                        tags "PortalComponent"
                    }

                    accessRequest = component "Access Request Workflow" {
                        description "Создаёт запросы доступа и передаёт их на согласование владельцам данных."
                        technology "Workflow component"
                        tags "PortalComponent" "Security"
                    }

                    reportDesigner = component "Report Designer" {
                        description "Позволяет выбирать метрики, измерения, фильтры и визуализации."
                        technology "Report builder"
                        tags "PortalComponent"
                    }

                    queryFacade = component "Query Facade" {
                        description "Формирует безопасные запросы к Semantic Layer и применяет ограничения пользователя."
                        technology "Backend API"
                        tags "PortalComponent"
                    }

                    savedReports = component "Saved Report Repository" {
                        description "Хранит метаданные пользовательских отчётов без копирования аналитических данных."
                        technology "Relational database"
                        tags "PortalComponent" "DataStore"
                    }

                    exportService = component "Controlled Export Service" {
                        description "Формирует контролируемые выгрузки с учётом политик и лимитов."
                        technology "Backend worker"
                        tags "PortalComponent" "Security"
                    }

                    portalAudit = component "Portal Audit Client" {
                        description "Фиксирует запросы, экспорт, изменение отчётов и операции доступа."
                        technology "Audit client"
                        tags "PortalComponent" "Security"
                    }
                }

                powerBi = container "Power BI" {
                    description "Средство визуализации, использующее управляемые метрики вместо прямого доступа к legacy DWH."
                    technology "Microsoft Power BI"
                    tags "Portal"
                }
            }
        }

        // Пользователи

        businessUser -> selfServicePortal "Строит и сохраняет отчёты" "HTTPS"
        dataSteward -> selfServicePortal "Управляет публикацией и доступностью дата-продуктов" "HTTPS"
        dataSteward -> dataCatalog "Управляет метаданными, SLA и качеством" "HTTPS"
        platformEngineer -> operationsSecurity "Контролирует состояние платформы и инциденты" "HTTPS"

        // Внешние партнёры и регуляторы

        pharmacyPartner -> apiGateway "Передаёт партнёрские данные и команды" "HTTPS / mTLS"
        medicalDeviceFleet -> apiGateway "Передаёт телеметрию и события устройств" "HTTPS / MQTT"
        bankingDomain -> regulator "Передаёт обязательную отчётность" "Защищённый канал"

        // Legacy

        legacyPowerBuilder -> compatibilityLayer "Использует временные адаптеры до отключения" "Legacy protocol" {
            tags "LegacyBridge"
        }

        legacyDwh -> compatibilityLayer "Передаёт изменения через CDC и batch export" "CDC / SQL" {
            tags "LegacyBridge"
        }

        legacyCamel -> compatibilityLayer "Передаёт legacy-сообщения" "Apache Camel" {
            tags "LegacyBridge"
        }

        compatibilityLayer -> eventPlatform "Публикует нормализованные события переходного периода" "Kafka" {
            tags "LegacyBridge" "Async"
        }

        compatibilityLayer -> dataProcessing "Передаёт исторические данные для миграции" "Batch / CDC" {
            tags "LegacyBridge"
        }

        // Доступ

        apiGateway -> identityProvider "Проверяет идентичность, токены и права" "OIDC / OAuth 2.0"
        apiGateway -> b2bGateway "Маршрутизирует партнёрские интеграции" "HTTPS"

        apiGateway -> customerDomain "Вызывает клиентские операции" "REST / gRPC"
        apiGateway -> patientFlowDomain "Вызывает операции записи и посещений" "REST / gRPC"
        apiGateway -> clinicalDomain "Вызывает защищённые клинические операции" "REST / gRPC" {
            tags "SensitiveFlow"
        }

        apiGateway -> clinicalFinanceDomain "Вызывает финансовые операции клиник" "REST / gRPC"
        apiGateway -> bankingDomain "Вызывает банковские операции" "REST / gRPC" {
            tags "SensitiveFlow"
        }

        apiGateway -> aiDomain "Запускает разрешённые AI-сценарии" "REST / gRPC"
        apiGateway -> corporateDomain "Вызывает корпоративные операции" "REST / gRPC"

        b2bGateway -> pharmacyDomain "Передаёт нормализованные партнёрские команды" "REST / Events"
        b2bGateway -> deviceDomain "Передаёт нормализованные события оборудования" "Events"

        clinicalDomain -> aiDomain "Передаёт разрешённые клинические данные в защищённом контуре" "Protected API" {
            tags "SensitiveFlow"
        }

        // События доменов

        customerDomain -> eventPlatform "Публикует события клиентов и согласий" "Kafka" {
            tags "Async"
        }

        patientFlowDomain -> eventPlatform "Публикует события записей и посещений" "Kafka" {
            tags "Async"
        }

        clinicalDomain -> eventPlatform "Публикует только разрешённые агрегаты и метаданные" "Kafka" {
            tags "Async" "SensitiveFlow"
        }

        clinicalFinanceDomain -> eventPlatform "Публикует события счетов и оплат" "Kafka" {
            tags "Async"
        }

        bankingDomain -> eventPlatform "Публикует разрешённые банковские события" "Kafka" {
            tags "Async" "SensitiveFlow"
        }

        aiDomain -> eventPlatform "Публикует события выполнения и качества моделей" "Kafka" {
            tags "Async"
        }

        pharmacyDomain -> eventPlatform "Публикует события заказов, остатков и поставок" "Kafka" {
            tags "Async"
        }

        deviceDomain -> eventPlatform "Публикует телеметрию и технические события" "Kafka" {
            tags "Async"
        }

        corporateDomain -> eventPlatform "Публикует корпоративные события" "Kafka" {
            tags "Async"
        }

        eventPlatform -> schemaRegistry "Проверяет и получает версии схем" "Schema Registry API"
        eventPlatform -> dataProcessing "Передаёт события в аналитический контур" "Kafka"

        // Аналитическая платформа

        dataProcessing -> lakehouse "Записывает проверенные данные и дата-продукты" "Iceberg / Parquet"
        dataProcessing -> dataCatalog "Публикует metadata, lineage и quality score" "Metadata API"
        dataProcessing -> operationsSecurity "Публикует технические и audit-события" "OpenTelemetry / Events"

        querySemantic -> lakehouse "Выполняет управляемые аналитические запросы" "SQL"
        querySemantic -> dataCatalog "Получает схемы, политики и описания метрик" "Metadata API"

        selfServicePortal -> identityProvider "Аутентифицирует пользователей" "OIDC"
        selfServicePortal -> dataCatalog "Ищет разрешённые дата-продукты" "HTTPS"
        selfServicePortal -> querySemantic "Выполняет запросы через Semantic Layer" "HTTPS / SQL"
        selfServicePortal -> operationsSecurity "Передаёт audit-события" "Events"

        powerBi -> querySemantic "Получает управляемые метрики и аналитические данные" "SQL / API"

        eventPlatform -> operationsSecurity "Передаёт consumer lag, ошибки, DLQ и audit-события" "Metrics / Events"
        clinicalDomain -> operationsSecurity "Передаёт аудит доступа к клиническим данным" "Audit events"
        bankingDomain -> operationsSecurity "Передаёт аудит банковских операций" "Audit events"

        // Компоненты Data Processing Platform

        eventPlatform -> eventConsumer "Передаёт доменные события" "Kafka"
        compatibilityLayer -> cdcIngestion "Передаёт изменения legacy-систем" "CDC"
        b2bGateway -> ingestionApi "Передаёт разрешённые внешние наборы данных" "HTTPS"

        ingestionApi -> contractValidator "Передаёт входной набор на проверку"
        cdcIngestion -> contractValidator "Передаёт legacy-изменения на проверку"
        eventConsumer -> contractValidator "Передаёт событие на проверку"

        contractValidator -> schemaRegistry "Получает и проверяет схему" "Schema Registry API"
        contractValidator -> policyEnforcement "Передаёт валидированные данные"

        policyEnforcement -> streamProcessor "Разрешает потоковую обработку"
        policyEnforcement -> batchOrchestrator "Разрешает batch-обработку"
        policyEnforcement -> auditEmitter "Фиксирует результат применения политик"

        streamProcessor -> dataQuality "Передаёт потоковые агрегаты на проверку"
        batchOrchestrator -> transformationEngine "Запускает batch-трансформации"
        transformationEngine -> dataQuality "Передаёт преобразованные данные на проверку"

        dataQuality -> lakehouseWriter "Передаёт прошедшие проверки данные"
        dataQuality -> metadataPublisher "Передаёт quality score и результаты проверок"

        lakehouseWriter -> lakehouse "Записывает таблицы и snapshots" "Iceberg / Parquet"
        metadataPublisher -> dataCatalog "Публикует metadata и lineage" "Metadata API"
        auditEmitter -> operationsSecurity "Публикует audit-события" "Events"

        // Компоненты Self-Service Portal

        businessUser -> portalWeb "Работает с отчётами" "HTTPS"
        dataSteward -> portalWeb "Управляет дата-продуктами и доступом" "HTTPS"

        portalWeb -> authenticationAdapter "Передаёт пользовательскую сессию"
        portalWeb -> catalogSearch "Ищет данные и метрики"
        portalWeb -> accessRequest "Создаёт запрос доступа"
        portalWeb -> reportDesigner "Конструирует отчёт"
        portalWeb -> exportService "Запрашивает контролируемую выгрузку"
        portalWeb -> portalAudit "Фиксирует пользовательские действия"

        authenticationAdapter -> identityProvider "Проверяет токен и атрибуты пользователя" "OIDC"
        catalogSearch -> dataCatalog "Ищет доступные дата-продукты" "HTTPS"
        accessRequest -> operationsSecurity "Передаёт запрос на согласование и аудит" "Workflow API"

        reportDesigner -> queryFacade "Формирует аналитический запрос"
        reportDesigner -> savedReports "Сохраняет описание отчёта"

        queryFacade -> querySemantic "Выполняет запрос с пользовательским контекстом" "HTTPS"
        queryFacade -> portalAudit "Фиксирует выполненный запрос"

        exportService -> queryFacade "Получает разрешённый набор данных"
        exportService -> portalAudit "Фиксирует операцию экспорта"

        portalAudit -> operationsSecurity "Передаёт события аудита" "Events"
    }

    views {
        container futurePlatform TargetContainers "Целевая контейнерная архитектура «Будущего 2.0» через три года." {
            include *
            autoLayout lr 350 250
            title "Будущее 2.0 — целевая архитектура, уровень контейнеров"
        }

        component dataProcessing DataPlatformComponents "Компоненты ingestion, обработки, контроля качества и публикации дата-продуктов." {
            include *
            autoLayout lr 300 220
            title "Платформа данных — уровень компонентов"
        }

        component selfServicePortal PortalComponents "Компоненты портала самообслуживания и построения отчётов." {
            include *
            autoLayout lr 300 220
            title "Портал самообслуживания — уровень компонентов"
        }

        styles {
            element "Person" {
                shape Person
                background #08427b
                color #ffffff
            }

            element "External" {
                background #6b7280
                color #ffffff
            }

            element "Legacy" {
                background #9ca3af
                color #111827
                border dashed
            }

            element "Domain" {
                background #2563eb
                color #ffffff
            }

            element "Sensitive" {
                background #b91c1c
                color #ffffff
            }

            element "Integration" {
                background #7c3aed
                color #ffffff
            }

            element "LegacyBridge" {
                background #a16207
                color #ffffff
                border dashed
            }

            element "DataPlatform" {
                background #047857
                color #ffffff
            }

            element "DataStore" {
                shape Cylinder
            }

            element "Portal" {
                background #c2410c
                color #ffffff
            }

            element "Access" {
                background #0369a1
                color #ffffff
            }

            element "Security" {
                background #374151
                color #ffffff
            }

            element "DataComponent" {
                shape Component
                background #34d399
                color #111827
            }

            element "PortalComponent" {
                shape Component
                background #fb923c
                color #111827
            }

            relationship "Async" {
                color #7c3aed
                style dashed
            }

            relationship "LegacyBridge" {
                color #a16207
                style dashed
            }

            relationship "SensitiveFlow" {
                color #b91c1c
                thickness 4
            }

            relationship "Relationship" {
                routing Orthogonal
            }
        }
    }

    configuration {
        scope softwaresystem
    }
}
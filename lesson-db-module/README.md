# Terraform RDS / Aurora Module

## Опис проєкту

Універсальний Terraform-модуль для розгортання баз даних Amazon RDS
та Amazon Aurora з підтримкою PostgreSQL і MySQL.

Тип бази даних визначається змінною `use_aurora`:

- `false` — окремий RDS instance;
- `true` — Aurora cluster із writer instance.

Модуль підтримує Multi-AZ, автоматичне резервне копіювання,
шифрування сховища, керування обліковими даними через AWS Secrets
Manager та налаштування параметрів бази даних.

## Структура проєкту

```text
lesson-db-module/
├── bootstrap/
│   └── iam/
├── charts/
├── evidence/
├── examples/
├── modules/
│   ├── argocd/
│   ├── ecr/
│   ├── eks/
│   ├── jenkins/
│   ├── rds/
│   │   ├── aurora.tf
│   │   ├── rds.tf
│   │   ├── shared.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── versions.tf
│   ├── s3-backend/
│   └── vpc/
├── backend.tf
├── main.tf
├── variables.tf
├── outputs.tf
├── terraform.tfvars.example
└── README.md
```

Модулі попередніх уроків збережено для подальшої інтеграції.
Поточна коренева конфігурація розгортає лише VPC та базу даних.
EKS, ECR, Jenkins та Argo CD не створюються.

## Архітектура

```mermaid
flowchart TD
    A[Root Terraform Configuration] --> V[VPC Module]
    A --> R[RDS Module]
    V --> S[Private Subnets in 3 AZs]
    S --> R
    R --> SG[Security Group]
    R --> SN[DB Subnet Group]
    R --> PG[DB Parameter Group]
    R --> C{use_aurora}
    C -->|false| DB[RDS Instance]
    C -->|true| AC[Aurora Cluster]
    AC --> W[Writer Instance]
    AC --> CP[Cluster Parameter Group]
    AC -->|multi_az = true| RD[Reader Instance]
    DB --> SM[AWS Secrets Manager]
    AC --> SM
    DB --> CW[CloudWatch Logs]
    AC --> CW
```

Бази даних розміщуються у приватних підмережах.
Публічний доступ вимкнено.

NAT Gateway у навчальній конфігурації вимкнено для зменшення
витрат на AWS.

## Можливості модуля

- RDS PostgreSQL та MySQL.
- Aurora PostgreSQL та MySQL.
- Умовне створення ресурсів через `use_aurora`.
- Multi-AZ для звичайного RDS.
- Додатковий Aurora reader в іншій Availability Zone.
- Спільний DB Subnet Group та Security Group.
- DB Parameter Group відповідно до вибраного рушія.
- Окремий Cluster Parameter Group для Aurora.
- Шифрування сховища.
- Керування master password через AWS Secrets Manager.
- Автоматичні резервні копії.
- Захист від випадкового видалення.
- Експорт логів до Amazon CloudWatch.
- Валідація вхідних змінних.
- Налаштування доступу через CIDR або Security Group.

## Параметри бази даних

### PostgreSQL та Aurora PostgreSQL

| Параметр | Значення | Apply method |
|---|---|---|
| max_connections | 100 | pending-reboot |
| log_statement | ddl | immediate |
| work_mem | 4096 kB | immediate |

### MySQL та Aurora MySQL

| Параметр | Значення |
|---|---|
| max_connections | 100 |
| slow_query_log | 1 |
| log_output | FILE |

Параметри `log_statement` та `work_mem` специфічні для PostgreSQL,
тому для MySQL використовуються відповідні параметри логування.

Стандартні параметри можна перевизначити через `db_parameters`.
Для Aurora додатково доступна змінна `cluster_parameters`.

Значення параметрів необхідно адаптувати до навантаження,
обсягу пам'яті та вимог конкретного застосунку.

## Вхідні змінні модуля

| Змінна | Тип | Default | Опис |
|---|---|---|---|
| name | string | Required | Ідентифікатор ресурсів |
| use_aurora | bool | false | Створення Aurora замість RDS |
| engine | string | postgres | PostgreSQL або MySQL |
| engine_version | string | null | Версія рушія; null використовує версію AWS за замовчуванням |
| instance_class | string | db.t4g.medium | Клас DB instance |
| multi_az | bool | true | Multi-AZ для RDS або додатковий Aurora reader |
| vpc_id | string | Required | Ідентифікатор VPC |
| subnet_ids | list(string) | Required | Приватні підмережі щонайменше у двох AZ |
| allowed_cidr_blocks | set(string) | [] | Дозволені IPv4 CIDR |
| allowed_security_group_ids | set(string) | [] | Дозволені Security Groups |
| database_name | string | appdb | Назва початкової бази |
| master_username | string | dbadmin | Ім'я адміністратора |
| allocated_storage | number | 20 | Початковий розмір RDS storage, GiB |
| max_allocated_storage | number | 100 | Максимальний розмір RDS storage; 0 вимикає autoscaling |
| storage_type | string | gp3 | Тип RDS storage: gp2 або gp3 |
| backup_retention_period | number | 7 | Термін зберігання резервних копій, днів |
| deletion_protection | bool | true | Захист від видалення |
| skip_final_snapshot | bool | false | Пропустити фінальний snapshot |
| apply_immediately | bool | false | Негайне застосування змін |
| auto_minor_version_upgrade | bool | true | Автоматичне оновлення minor version |
| kms_key_id | string | null | ARN власного KMS key |
| db_parameters | map(object) | {} | Додаткові параметри DB instance |
| cluster_parameters | map(object) | {} | Додаткові параметри Aurora cluster |
| tags | map(string) | {} | Додаткові теги ресурсів |

Змінні `allocated_storage`, `max_allocated_storage` та `storage_type`
застосовуються лише до звичайного RDS. Aurora використовує власний
механізм керування сховищем.

Змінні `db_parameters` та `cluster_parameters` мають тип:

```hcl
map(object({
  value        = string
  apply_method = optional(string, "pending-reboot")
}))
```

## Outputs

| Output | Опис |
|---|---|
| identifier | Ідентифікатор RDS instance або Aurora cluster |
| engine | Фактичний тип рушія |
| engine_version | Фактична версія рушія |
| use_aurora | Ознака використання Aurora |
| endpoint | Hostname бази даних |
| reader_endpoint | Aurora reader endpoint або null для RDS |
| port | Порт підключення |
| database_name | Назва бази даних |
| master_username | Ім'я адміністратора |
| master_user_secret_arn | ARN секрету з обліковими даними |
| security_group_id | Ідентифікатор Security Group |
| db_subnet_group_name | Назва DB Subnet Group |
| parameter_group_name | Назва DB Parameter Group |
| cluster_parameter_group_name | Назва Cluster Parameter Group або null |
| arn | ARN бази даних |

## Приклади використання

### RDS PostgreSQL

```hcl
module "rds" {
  source = "./modules/rds"

  name           = "application-db"
  use_aurora     = false
  engine         = "postgres"
  engine_version = "18.3"
  instance_class = "db.t4g.medium"
  multi_az       = true

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  database_name  = "appdb"
  master_username = "dbadmin"

  allowed_cidr_blocks = ["10.0.4.0/24"]

  tags = {
    Environment = "production"
    Project     = "application"
  }
}
```

### Aurora PostgreSQL

```hcl
module "rds" {
  source = "./modules/rds"

  name           = "application-aurora"
  use_aurora     = true
  engine         = "postgres"
  engine_version = "17.9"
  instance_class = "db.t4g.medium"
  multi_az       = true

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  database_name   = "appdb"
  master_username = "dbadmin"

  allowed_cidr_blocks = ["10.0.4.0/24"]

  db_parameters = {
    max_connections = {
      value        = "150"
      apply_method = "pending-reboot"
    }
  }

  tags = {
    Environment = "production"
    Project     = "application"
  }
}
```

Версії рушіїв та класи інстансів повинні бути доступними
у вибраному AWS Region.

Зміна `use_aurora` або рушія в існуючій конфігурації може
призвести до заміни ресурсів. Модуль не виконує автоматичну
міграцію даних між RDS та Aurora.

## Вимоги

- Terraform >= 1.10.0, < 2.0.0.
- AWS Provider ~> 6.0.
- AWS CLI v2.
- AWS account та налаштований AWS profile.
- IAM permissions для створення відповідних ресурсів.

Під час тестування використовувалися Terraform 1.17.3
та AWS Provider 6.75.0.

## Розгортання

### 1. Налаштування IAM

Для навчального AWS-акаунта додаткові IAM permissions
створюються через Terraform у директорії `bootstrap/iam`.

Конфігурація використовує наявну IAM group.
Перед запуском необхідно перевірити змінні
`admin_profile`, `iam_group_name`, `resource_prefix`
та `aws_region`.

```bash
terraform -chdir=bootstrap/iam init
terraform -chdir=bootstrap/iam plan
terraform -chdir=bootstrap/iam apply
```

Цей крок можна пропустити, якщо робочий AWS profile
вже має необхідні дозволи.

### 2. Налаштування AWS profile

```bash
export AWS_PROFILE=terraform-lesson-5
export AWS_DEFAULT_REGION=us-west-2

aws sts get-caller-identity
```

Для іншого AWS-акаунта необхідно використати власний profile.

### 3. Створення Terraform backend

```bash
terraform -chdir=bootstrap init
terraform -chdir=bootstrap plan
terraform -chdir=bootstrap apply

terraform -chdir=bootstrap output -raw state_bucket_name
```

Назва створеного bucket повинна відповідати значенню
`bucket` у файлі `backend.tf`.

Перед розгортанням в іншому AWS-акаунті необхідно
адаптувати назву bucket та регіон.

Backend використовує:

- Amazon S3 для зберігання Terraform state.
- S3 Versioning.
- Server-side encryption.
- S3 Public Access Block.
- S3 native state locking через `use_lockfile`.

DynamoDB table збережено у bootstrap-модулі для сумісності
з попередніми уроками, але поточний backend її не використовує
для блокування state.

### 4. Ініціалізація проєкту

```bash
cp terraform.tfvars.example terraform.tfvars

terraform init -reconfigure
terraform fmt -check -recursive
terraform validate
```

### 5. Планування та розгортання

```bash
terraform plan -out=rds.tfplan
terraform apply rds.tfplan
terraform output
```

## Готові конфігурації

У директорії `examples/` доступні шість сценаріїв:

| Файл | Конфігурація |
|---|---|
| rds-postgres.tfvars.example | RDS PostgreSQL |
| rds-mysql.tfvars.example | RDS MySQL |
| aurora-postgres.tfvars.example | Aurora PostgreSQL |
| aurora-mysql.tfvars.example | Aurora MySQL |
| rds-postgres-multi-az.tfvars.example | RDS PostgreSQL Multi-AZ |
| aurora-postgres-multi-az.tfvars.example | Aurora PostgreSQL із reader |

Приклад планування Aurora:

```bash
terraform plan \
  -var-file=examples/aurora-postgres.tfvars.example \
  -out=aurora.tfplan
```

Для незалежного тестування конфігурацій необхідно
використовувати окремі Terraform states або видаляти
попереднє навчальне середовище перед зміною сценарію.

## Production та навчальна конфігурації

Модуль має безпечніші значення за замовчуванням,
які коренева навчальна конфігурація перевизначає
для зменшення витрат та спрощення очищення.

| Параметр | Module default | Learning environment |
|---|---|---|
| instance_class | db.t4g.medium | db.t4g.micro |
| multi_az | true | false |
| backup_retention_period | 7 | 1 |
| deletion_protection | true | false |
| skip_final_snapshot | false | true |
| apply_immediately | false | true |

Для Aurora у готових прикладах використовується
`db.t4g.medium`.

Перед використанням у production необхідно додатково
визначити вимоги до доступності, резервного копіювання,
моніторингу, продуктивності, IAM та мережевого доступу.

## Результати тестування

Усі шість конфігурацій успішно пройшли Terraform plan.

| Конфігурація | Plan | Apply | Cleanup |
|---|---|---|---|
| RDS PostgreSQL | Passed | Passed | Passed |
| RDS MySQL | Passed | Not tested | N/A |
| Aurora PostgreSQL | Passed | AWS Free Plan restriction | Passed |
| Aurora MySQL | Passed | AWS Free Plan restriction | Passed |
| RDS PostgreSQL Multi-AZ | Passed | Not tested | N/A |
| Aurora PostgreSQL Multi-AZ | Passed | Not tested | N/A |

### Практична перевірка RDS PostgreSQL

Було успішно створено RDS PostgreSQL 18.3
із такими характеристиками:

- Instance class: db.t4g.micro.
- Instance status: available.
- Storage: 20 GiB, gp3.
- Storage encryption: enabled.
- Public access: disabled.
- Multi-AZ: disabled.
- Backup retention: 1 day.
- Master password: AWS Secrets Manager.

Через AWS CLI перевірено конфігурацію DB instance
та значення параметрів `max_connections`,
`log_statement` і `work_mem`.

Результати перевірки збережено у директорії `evidence/`.

Підключення до бази даних та виконання SQL-запитів
не тестувалися.

### Обмеження AWS Free Plan

Під час практичного тестування Aurora MySQL AWS API
повернув помилку:

```text
FreeTierRestrictionError:
The specified cluster engine type is not available
with free plan accounts.
Available engine types: [aurora-postgresql]
```

Під час тестування Aurora PostgreSQL отримано:

```text
FreeTierRestrictionError:
To use Aurora clusters with free plan accounts
you need to set WithExpressConfiguration.
```

Стандартну конфігурацію Aurora збережено відповідно
до архітектури універсального модуля.

Повноцінне практичне розгортання Aurora не підтверджено
через обмеження AWS Free Plan.

Після невдалих спроб усі частково створені ресурси
успішно видалено через Terraform.

## Видалення інфраструктури

Для навчальної конфігурації:

```bash
terraform plan -destroy -out=destroy.tfplan
terraform apply destroy.tfplan
terraform state list
```

Якщо використовувався окремий файл змінних,
необхідно передати той самий `-var-file`.

Для production-конфігурації перед видаленням необхідно
окремо вимкнути `deletion_protection` та застосувати зміни.
За замовчуванням створюється фінальний snapshot.

Перед повторним використанням того самого ідентифікатора
необхідно перевірити, чи не існує snapshot із відповідною назвою.

Backend та IAM permissions видаляються лише після
видалення основної інфраструктури.

Перед видаленням S3 bucket необхідно зберегти потрібні
версії state та очистити всі версії об'єктів і delete markers.

CloudWatch Log Groups, автоматично створені AWS,
можуть потребувати окремого очищення.

Після завершення тестування ресурси поточного уроку
видалено, включно з S3 backend, DynamoDB, IAM policy
та автоматично створеною CloudWatch Log Group.

Усі операції виконувалися через Terraform та AWS CLI,
без використання AWS Management Console.

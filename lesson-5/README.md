# Lesson 5 — Terraform Infrastructure on AWS

Навчальний IaC-проєкт: S3 + DynamoDB для Terraform state, VPC з шістьма підмережами та приватний ECR.
Регіон: **us-west-2 (Oregon)**. Для цього уроку використовується **один** NAT Gateway, щоб зменшити витрати.

## Структура

```text
lesson-5/
├── main.tf                  # AWS provider і виклики всіх трьох модулів
├── backend.tf               # Часткова конфігурація S3 backend
├── outputs.tf               # Загальні outputs
├── .gitignore
├── README.md
└── modules/
    ├── s3-backend/
    │   ├── s3.tf            # Бакет, версіювання, шифрування, block public access
    │   ├── dynamodb.tf      # Таблиця LockID для state locking
    │   ├── variables.tf
    │   └── outputs.tf
    ├── vpc/
    │   ├── vpc.tf           # VPC, 3 публічні + 3 приватні subnet, IGW, NAT, EIP
    │   ├── routes.tf        # Public route -> IGW, private route -> NAT
    │   ├── variables.tf
    │   └── outputs.tf
    └── ecr/
        ├── ecr.tf           # Приватний ECR, scan on push, policy доступу
        ├── variables.tf
        └── outputs.tf
```

## Призначення модулів

- **s3-backend:** створює приватний S3-бакет з увімкненим versioning і AES256 encryption; DynamoDB-таблицю `terraform-locks` з ключем `LockID` (тип String). Назва бакета формується з ID AWS-акаунта, щоб не конфліктувати з іменами інших користувачів.
- **vpc:** створює VPC `10.0.0.0/16`, публічні `10.0.1.0/24`—`10.0.3.0/24`, приватні `10.0.4.0/24`—`10.0.6.0/24`, Internet Gateway, один NAT Gateway, Elastic IP та дві таблиці маршрутизації. NAT Gateway розміщено в першій публічній підмережі: це дешевше, проте не забезпечує відмовостійкості при втраті цієї AZ.
- **ecr:** приватний репозиторій `lesson-5-ecr`, `scan_on_push = true`, шифрування та repository policy для поточного AWS-акаунта. Для Docker login також потрібен IAM-дозвіл `ecr:GetAuthorizationToken`.

## Вимоги

- Terraform >= 1.10
- AWS CLI v2, сконфігурований AWS профіль із правами на S3, DynamoDB, VPC, ECR, EC2, STS
- Доступ до AWS в **us-west-2**
- Bash (наприклад WSL Ubuntu)

Перед запуском перевірте автентифікацію:

```bash
aws sts get-caller-identity
```

За потреби налаштуйте `aws configure` або змінну `AWS_PROFILE`.

## Перший запуск: обов'язково у два етапи

**Причина:** Terraform не може підключитися до S3 backend, якщо бакета ще немає. Тому спочатку створюємо backend ресурси з локальним state.

З каталогу `lesson-5`:

```bash
# 1. Отримати ID поточного AWS-акаунта і сформувати назву бакета.
export AWS_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
export TF_STATE_BUCKET="iamyurkas-lesson-5-state-${AWS_ACCOUNT_ID}"
echo "$TF_STATE_BUCKET"

# 2. Завантажити провайдери, залишивши state локальним.
terraform init -backend=false
terraform fmt -check -recursive
terraform validate

# 3. Створити тільки S3/DynamoDB backend ресурси.
# -target застосовано лише для початкового bootstrap.
terraform apply -target=module.s3_backend

# 4. Перенести state з локального файлу до S3.
# Підтвердіть міграцію, коли Terraform запитає.
terraform init -migrate-state -backend-config="bucket=${TF_STATE_BUCKET}"

# 5. Створити решту інфраструктури.
terraform plan
terraform apply

# 6. Перевірити результат.
terraform output
terraform state list
```

Зверніть увагу: `backend.tf` використовує **partial backend configuration**. Параметр `bucket` передається через `-backend-config`, оскільки назва залежить від AWS-акаунта. Не використовуйте звичайний `terraform init` в зовсім новому клоні, доки не передали цей параметр. Для повторної ініціалізації іншого клону:

```bash
export TF_STATE_BUCKET="iamyurkas-lesson-5-state-$(aws sts get-caller-identity --query Account --output text)"
terraform init -backend-config="bucket=${TF_STATE_BUCKET}"
```

У `backend.tf` використано і `dynamodb_table = "terraform-locks"` (за вимогою курсу), і `use_lockfile = true` (новий механізм S3 locking). **DynamoDB locking deprecated**, але ще підтримується в зазначених версіях Terraform. Не видаляйте цю таблицю до перенесення state.

## Що перевірити в AWS

1. **S3**: bucket `iamyurkas-lesson-5-state-<ACCOUNT_ID>`, versioning Enabled, public access Blocked; об'єкт `lesson-5/terraform.tfstate` після міграції.
2. **DynamoDB**: таблиця `terraform-locks`, partition key `LockID` (String).
3. **VPC**: одна VPC, рівно 3 public і 3 private subnet у трьох AZ, 1 Internet Gateway, 1 NAT Gateway та route tables.
4. **ECR**: приватний репозиторій `lesson-5-ecr`, scan on push, repository policy.

Збережіть скриншоти для себе за потреби. У GitHub додавайте **лише код**, не локальні файли state, не паролі та не AWS access keys.

## Прибирання ресурсів: безпечний порядок

**Увага:** один NAT Gateway та його public IPv4 генерують погодинні витрати, навіть якщо трафіку немає. Не залишайте проєкт увімкненим на ніч.

Звичайний `terraform destroy` не слід запускати для всієї конфігурації, коли S3 все ще є активним backend: команда намагатиметься видалити бакет, з якого сама читає state.

1. Спочатку видаліть ресурси, що можуть коштувати грошей:

```bash
terraform destroy -target=module.ecr -target=module.vpc
```

2. Збережіть резервну копію state **поза Git**:

```bash
terraform state pull > lesson5-state-backup.json
```

3. Тимчасово приберіть backend-конфігурацію та перенесіть state назад на локальний диск:

```bash
mv backend.tf backend.tf.off
terraform init -migrate-state
terraform state list
```

Підтвердіть міграцію, коли Terraform запропонує. **Переконайтеся, що локальний `terraform.tfstate` існує і містить ресурси `module.s3_backend`!** Не продовжуйте, якщо міграція не вдалася.

4. У **AWS S3 Console** відкрийте саме навчальний bucket `iamyurkas-lesson-5-state-<ACCOUNT_ID>` та скористайтеся **Empty**. Очистіть *усі версії об'єктів і delete markers*, оскільки `force_destroy = false` захищає бакет від випадкового видалення.
5. Тепер, коли state локальний, видаліть залишок ресурсів:

```bash
terraform destroy
```

6. Поверніть файл конфігурації для GitHub/архіву:

```bash
mv backend.tf.off backend.tf
```

**Примітка:** `-target` використовується тут лише для контрольованого завершення навчального проєкту. У звичайній роботі рекомендовано повний `terraform plan/apply/destroy` без `-target`. У виробничих проєктах backend зазвичай винесено в окремий Terraform stack.

## Git / здача

У корені репозиторію:

```bash
git switch -c lesson-5
git add lesson-5
git commit -m "Add Terraform modules for S3, VPC, and ECR"
git push -u origin lesson-5
```

Гілка: <https://github.com/iamyurkas/my-microservice-project/tree/lesson-5>

Для LMS створіть ZIP з директорією `lesson-5` (не включайте `.terraform`, `terraform.tfstate`, secrets чи `.git`). Назва за вимогою курсу: `ДЗ5_ПІБ.zip`.

## Офіційна документація

- <https://developer.hashicorp.com/terraform/language/backend/s3>
- <https://developer.hashicorp.com/terraform/cli/commands/init>
- <https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateway-pricing.html>
- <https://docs.aws.amazon.com/AmazonECR/latest/userguide/repository-policies.html>

# ME/CFS Informationsportal

Mehrsprachige (DE/EN) Informationswebsite zu ME/CFS (Myalgische Enzephalomyelitis / Chronisches Fatigue-Syndrom) mit integriertem Community-Forum.

## Tech-Stack

- **Frontend**: [Astro](https://astro.build) (SSR hybrid) + [Tailwind CSS](https://tailwindcss.com) v4
- **Infrastruktur**: [Terraform](https://www.terraform.io/) (vollständig als IaC)
- **Hosting**: [AWS Amplify Hosting](https://aws.amazon.com/amplify/) (Frontend)
- **Auth**: AWS Cognito (User Pool + Identity Pool)
- **Storage**: AWS S3 (Dokument-Downloads + Discourse-Backups)
- **Forum**: [Discourse](https://www.discourse.org/) (Self-hosted auf EC2, Docker)
- **E-Mail**: AWS SES (SMTP für Discourse)
- **SSO**: DiscourseConnect (Cognito ↔ Discourse)

## Projektstruktur

```
├── terraform/                # AWS-Infrastruktur (IaC)
│   ├── main.tf               # Provider, Data Sources
│   ├── variables.tf           # Alle Variablen
│   ├── cognito.tf             # Cognito User Pool, Identity Pool, IAM-Rollen
│   ├── s3.tf                  # S3 Buckets (Downloads + Discourse-Backups)
│   ├── ec2.tf                 # EC2 für Discourse (Security Group, EIP)
│   ├── ses.tf                 # SES E-Mail + SMTP-User
│   └── outputs.tf             # Alle Outputs + .env-Generierung
├── public/                    # Statische Dateien (Favicon etc.)
├── src/
│   ├── components/            # Astro-Komponenten
│   │   ├── Nav.astro
│   │   ├── Hero.astro
│   │   ├── WhatIsCFS.astro
│   │   ├── CommunitySection.astro
│   │   ├── DownloadSection.astro
│   │   ├── Footer.astro
│   │   └── LanguageSwitcher.astro
│   ├── i18n/                  # Übersetzungen (DE + EN)
│   ├── layouts/BaseLayout.astro
│   ├── lib/amplify.ts         # AWS Amplify JS SDK Konfiguration
│   ├── pages/
│   │   ├── api/sso.ts         # DiscourseConnect SSO-Endpoint (SSR)
│   │   ├── de/                # Deutsche Seiten
│   │   └── en/                # Englische Seiten
│   └── styles/global.css      # Tailwind CSS + Custom Theme
├── astro.config.mjs
├── amplify.yml                # Amplify Hosting Build-Spec
├── .env.example               # Umgebungsvariablen-Template
└── package.json
```

## Schnellstart

### 1. Infrastruktur erstellen (Terraform)

**Voraussetzung**: AWS CLI konfiguriert (`aws configure`), Terraform installiert.

```bash
cd terraform

# Variablen anpassen (optional)
cat > terraform.tfvars <<EOF
aws_region            = "eu-central-1"
environment           = "dev"
ssh_public_key        = "$(cat ~/.ssh/id_rsa.pub)"
ssh_allowed_cidr      = "$(curl -s ifconfig.me)/32"
ses_email_identity    = "noreply@example.com"
discourse_sso_secret  = "$(openssl rand -hex 32)"
EOF

# Infrastruktur erstellen
terraform init
terraform plan
terraform apply

# .env automatisch generieren
terraform output -raw dotenv_content > ../.env
```

Terraform erstellt:
- **Cognito** User Pool + Identity Pool (mit IAM-Rollen für S3-Zugriff)
- **S3** Downloads-Bucket + Discourse-Backups-Bucket (verschlüsselt, versioniert)
- **EC2** Instanz mit Docker + Elastic IP (Discourse-ready)
- **SES** E-Mail-Identität + SMTP-User
- **IAM** Minimale Berechtigungen für Discourse (Backup + E-Mail)

### 2. Lokale Entwicklung (Astro)

```bash
# Dependencies installieren
npm install

# .env wurde in Schritt 1 generiert, oder manuell:
# cp .env.example .env

# Entwicklungsserver starten
npm run dev
```

Die Website ist unter `http://localhost:4321` erreichbar.

### 3. Discourse Forum einrichten

```bash
# SSH auf die EC2-Instanz (IP aus Terraform Output)
ssh ubuntu@$(cd terraform && terraform output -raw discourse_public_ip)

# Discourse Setup starten
cd /var/discourse
sudo ./discourse-setup
```

Während `discourse-setup` werden folgende Werte benötigt (alle aus Terraform Outputs):

| Eingabe | Wert (Terraform Output) |
|---|---|
| Hostname | Elastic IP oder Domain |
| SMTP address | `terraform output ses_smtp_host` |
| SMTP port | 587 |
| SMTP username | `terraform output ses_smtp_username` |
| SMTP password | `terraform output -raw ses_smtp_password` |
| Notification email | Die in `ses_email_identity` konfigurierte Adresse |

**Nach der Installation** in Discourse Admin → Settings:

1. **DiscourseConnect SSO**:
   - `discourse_connect_url` → `http://DEINE-WEBSITE/api/sso`
   - `discourse_connect_secret` → gleicher Wert wie `DISCOURSE_SSO_SECRET` in `.env`
   - `enable_discourse_connect` → ✓

2. **Backups → S3**:
   - `s3_backup_bucket` → `terraform output s3_discourse_backups_bucket`
   - `s3_access_key_id` → `terraform output discourse_backup_s3_access_key`
   - `s3_secret_access_key` → `terraform output -raw discourse_backup_s3_secret_key`
   - `s3_region` → `eu-central-1`

### 4. Frontend deployen (Amplify Hosting)

Verbinde das Git-Repository in der [AWS Amplify Console](https://console.aws.amazon.com/amplify/). Die `amplify.yml` konfiguriert den Build automatisch.

## Terraform Outputs

Alle Werte auf einen Blick:
```bash
cd terraform
terraform output                          # Alle Outputs
terraform output -raw dotenv_content      # .env-Datei generieren
terraform output discourse_ssh_command    # SSH-Befehl
terraform output -raw ses_smtp_password   # SMTP-Passwort (sensitiv)
```

## Infrastruktur zerstören

```bash
cd terraform
terraform destroy
```

> **Achtung**: Löscht alle AWS-Ressourcen inkl. EC2, S3-Buckets und Cognito User Pool.

## Lizenz

Private — Alle Rechte vorbehalten.

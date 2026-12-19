<div align="center">

# ⚡ Cirrus

**Open-source, self-hosted cloud deployment platform**
*By Polikey Bhuvan*

*A developer-focused control plane for self-hosted web app deployments.*

[![CI & Build Verification](https://github.com/polikeybhuvan/Cirrus/actions/workflows/ci.yml/badge.svg)](https://github.com/polikeybhuvan/Cirrus/actions/workflows/ci.yml)
[![Docker GHCR Backend](https://img.shields.io/badge/GHCR-Backend_Image-blue?logo=docker&logoColor=white)](https://github.com/polikeybhuvan/Cirrus/pkgs/container/cirrus-backend)
[![Docker GHCR Frontend](https://img.shields.io/badge/GHCR-Frontend_Image-blue?logo=docker&logoColor=white)](https://github.com/polikeybhuvan/Cirrus/pkgs/container/cirrus-frontend)
[![Latest Release](https://img.shields.io/github/v/release/polikeybhuvan/Cirrus?color=emerald&logo=github)](https://github.com/polikeybhuvan/Cirrus/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Node.js Version](https://img.shields.io/badge/node-%3E%3D24.0.0-brightgreen?logo=node.js)](https://nodejs.org)
[![Next.js 16](https://img.shields.io/badge/Next.js-16.5-black?logo=next.js)](https://nextjs.org)
[![NestJS](https://img.shields.io/badge/NestJS-11.x-red?logo=nestjs)](https://nestjs.com)

<p align="center">
  <a href="#-quickstart-1-command-installation">Quickstart</a> •
  <a href="#-system-architecture">Architecture</a> •
  <a href="#-features--capabilities">Features</a> •
  <a href="#-self-hosting-guide">Deployment Guide</a> •
  <a href="docs/portfolio-demo.md">Portfolio Demo</a> •
  <a href="docs/public-demo.md">Temporary Live Demo</a> •
  <a href="#-updating--maintenance">Upgrades</a> •
  <a href="#-environment-configuration">Configuration</a>
</p>

</div>

---

## 📌 Overview

**Cirrus** is an early-stage, self-hosted control plane for deploying web apps and experimenting with cloud services. It combines a Next.js dashboard, a NestJS API, Docker-based app builds, Traefik routing, and local service containers. It is maintained as an open-source portfolio project and is still under active development; evaluate features against the current code and deployment environment before using it in production.

The local demo and deployment path are verified with a public Express application. OAuth providers, GitHub App automation, AI integrations, mail delivery, custom domains, and public hosting each require provider configuration and separate validation.

---

## 💻 Run a Local Demo

The development Compose stack starts the dashboard, API, PostgreSQL, MySQL, MongoDB, Redis, and MinIO. It uses local-only demo credentials; do not reuse them on a public server.

Requirements: Docker Desktop or Docker Engine with the Compose plugin, plus internet access for the first image build.

```bash
docker compose up --build -d
```

Open the dashboard at `http://localhost:3001` and the API at `http://localhost:5000`. The local Compose setup synchronizes the SQLite schema automatically at startup, binds published service ports to localhost, and grants platform admin to the first development account. Local app deployments use Traefik over HTTP at `http://<project-slug>.localhost` and require local port 80 to be available; production HTTPS is configured separately by the production Compose file. To stop the stack, run `docker compose down`. Add `-v` only when you intend to erase the local database and storage volumes.

For a temporary read-only public walkthrough, see [docs/public-demo.md](docs/public-demo.md). It uses random Cloudflare Quick Tunnel URLs and is available only while the host computer and Docker services stay online.

Google/GitHub sign-in, GitHub App deployments, NVIDIA AI features, and outbound email need provider credentials and are not configured by the local demo defaults. For OAuth testing, copy `.env.example` to `.env`, set the Google/GitHub client ID and secret pairs, then rebuild with `docker compose up --build -d`. Register `http://localhost:3001/auth/callback/google` and `http://localhost:3001/auth/callback/github` as the provider callback URLs. The frontend client IDs are build-time settings; changing them requires rebuilding the frontend.

---

## ⚡ Quickstart: 1-Command Installation

Run the guided installer on a Linux server you control:

```bash
curl -fsSL https://raw.githubusercontent.com/polikeybhuvan/Cirrus/main/install.sh | bash
```

The installer expects an interactive shell, a public server, a domain whose DNS points to that server, and inbound ports 80 and 443. It can install Docker, generate credentials, create persistent directories, and start the Compose stack. **This does not provide free hosting**; the server and domain may have costs, and certificate issuance depends on working DNS and network access.

> **What the installer automates:**
> 1. Detects OS and installs Docker Engine & Docker Compose (if missing).
> 2. Prompts for your root domain (`yourdomain.com`) and Let's Encrypt email.
> 3. Generates cryptographically secure API keys and database credentials.
> 4. Sets up persistent storage directories and permissions under `/var/lib/cirrus/`.
> 5. Pulls pre-built multi-arch images from GitHub Container Registry (`ghcr.io`).
> 6. Configures Traefik v3 edge routing with automated TLS/SSL certificate issuance.

---

## 🔄 Updating & Maintenance

To update an existing installation. The update copies legacy KH Cloud data into Cirrus paths and keeps the original directories as a rollback copy. A brief restart interruption is expected:

```bash
curl -fsSL https://raw.githubusercontent.com/polikeybhuvan/Cirrus/main/update.sh | bash
```

Review `.env` before updating. The updater preserves the configuration and existing data. For installations upgraded from KH Cloud, legacy files remain under `/var/lib/kh-cloud/` until you verify Cirrus and remove the old copy yourself.

---

## 🗺️ System Architecture

```mermaid
flowchart TD
    Client["Client / Developer Browser"] -->|"HTTPS (Port 443)"| Traefik["Traefik v3 Edge Router & SSL Engine"]
    
    subgraph CorePlatform["Core Platform Services"]
        Traefik -->|"cloud.yourdomain.com"| Frontend["Next.js 16 Control Plane"]
        Traefik -->|"api.yourdomain.com"| Backend["NestJS 11 Cloud API Engine"]
        Traefik -->|"storage.yourdomain.com"| StorageCtrl["Object Storage Gateway"]
        Traefik -->|"auth.yourdomain.com"| Frontend
        Traefik -->|"admin.yourdomain.com"| Frontend
        Traefik -->|"Unmatched Subdomains (Priority 1)"| Custom404["Branded 404 Fallback Page"]
        Backend -->|"Internal TCP"| Redis[("Redis Rate Limiter & Cache")]
        Backend -->|"Internal SQLite/Prisma"| DB[("System State Database")]
        Backend -->|"Internal :9000"| MinIO[("MinIO S3 Storage Cluster")]
        Backend -->|"OpenAI-Compatible API"| NimAI["NVIDIA NIM AI Assistant"]
    end

    subgraph ManagedServices["Managed Cloud Workloads"]
        Backend -->|"Docker Engine Socket"| Containers["Deployed User Web Apps"]
        Backend -->|"Managed Containers"| ManagedDatabases["PostgreSQL / MySQL / Redis / MongoDB"]
        Backend -->|"In-Process V8 Sandbox"| EdgeFunctions["Edge Functions Runtime"]
    end

    GitHub["GitHub Webhooks"] -->|"GitOps Push Events"| Backend
```

---

## 🚀 Features & Capabilities

### 1. 🌐 Web App Hosting & Automated GitOps CI/CD
- **GitHub App Integration**: Grant repository permissions for imports and GitOps webhooks without using account-wide tokens.
- **Docker BuildKit Pipeline**: Build and run web apps from configured GitHub repositories.
- **Automatic SSL & Custom 404 Fallback**: Automated Let's Encrypt TLS certificate generation and renewal for all apex domains and custom subdomains, plus a Traefik catch-all router (`frontend-catchall`) serving a branded 404 page for non-existent or stopped project subdomains.
- **Environment Injection**: Build-time environment synthesis for static client apps and runtime Docker environment files, with redeploy controls.

### 2. 🗃️ Managed Databases (PostgreSQL, MySQL, Redis, MongoDB)
- **One-Click Provisioning**: Spin up isolated PostgreSQL (`5432`), MySQL (`3306`), Redis (`6379`), and MongoDB 7 (`27017`) instances with auto-synced credentials.
- **Interactive 2D Table Editor**: Spreadsheet-like data grid featuring sticky headers, column sorting, pagination, and inline CRUD record mutations.
- **Embedded SQL Console**: Execute raw SQL queries with formatted tabular result sets and execution timing.
- **HTTP REST Query Engine**: Securely perform database operations via RESTful endpoints authenticated by Team API keys (`kh_service_...` or `kh_anon_...`).
- **SDK Connection Snippets**: Ready-to-use boilerplate for Prisma ORM, SQLAlchemy, Node.js (`pg`, `mysql2`, `ioredis`), and Python (`requests`).

### 3. 📦 Universal S3-Compatible Object Storage
- **Universal File Support**: Upload, organize, and stream PDFs, images (JPG, PNG, WebP, SVG), video (MP4, WebM), audio (MP3, WAV), documents, and ZIP archives.
- **Integrated Previews**: In-dashboard PDF reader, HTML5 media player, and lossless image zoom viewer.
- **Deterministic URL Routing**:
  ```
  https://storage.yourdomain.com/:teamId/:bucketName/:objectKey
  ```
- **Standard S3 Protocol Compatibility**: Works out-of-the-box with AWS SDK v3, `boto3`, MinIO Client (`mc`), and standard HTTP clients.

### 4. ⚡ Serverless Edge Functions
- **Isolated Function Runtime**: Invoke JavaScript functions in a Node.js VM context. Runtime isolation and performance need workload-specific evaluation.
- **Pre-Bound Global Utilities**: Sandbox environment includes `req`, `env`, `storage` (S3 helpers), `db` (query runner), and `fetch`.
- **Flexible Invocations**: Call edge functions publicly or restrict access via Team API keys.

### 5. 👥 Multi-Tenant Team System, RBAC & Admin Approval
- **Admin-Approved Access**: New email/OAuth accounts require approval before accessing team resources.
- **Isolated Team Namespaces**: Multi-tenant architecture prevents naming collisions across teams.
- **Role-Based Access Control (RBAC)**: Enforces `OWNER`, `ADMIN`, `DEVELOPER`, and `VIEWER` permission hierarchies.
- **Team Invitations**: Manage team growth with secure email invites and role pre-assignment.
- **Scoped API Tokens**: Granular `anon` (client-safe) and `service_role` (elevated admin) tokens.

### 6. 🛡️ Rate Limiting & Security Controls
- **Edge Layer Protection**: Traefik network rate-limiting intercepts and throttles traffic before it reaches application processes.
- **Application Layer Sliding-Window**: Redis-backed token bucket algorithm in NestJS handles granular route rate-limiting.
- **Intelligent Auto-Ban Engine**: Automatically isolates abusive IP addresses with configurable TTL durations.
- **Defense-in-Depth Hardening**: Path-traversal guards on `StorageService` and `rootDirectory`, HTTP security headers (`X-Frame-Options`, `X-Content-Type-Options`, `Strict-Transport-Security`, `Referrer-Policy`, `x-powered-by` disabled), and clean CORS rejection.
### 7. 🛡️ Automated Disaster Recovery & Encrypted Remote Backups
- **AES-256-CBC PBKDF2 Encryption**: Snapshots include the platform SQLite database, MinIO files, SSL certificates (`acme.json`), and platform configuration (`.env`). They do not currently include PostgreSQL/MySQL/MongoDB/Redis data volumes, deployed app images/containers, or all app build files; keep independent backups for those resources.
- **Remote Sync**: Upload on demand to a **Private GitHub Backup Repository** (via GitHub Releases API) or **Remote S3 / Cloudflare R2 / AWS S3**. Use the host's scheduler if recurring backups are needed.
- **VPS Restore Script**: Restore the components included in a Cirrus snapshot onto a replacement VPS:
  ```bash
  curl -fsSL https://raw.githubusercontent.com/polikeybhuvan/Cirrus/main/restore.sh | bash
  ```

### 8. ✉️ Built-In Transactional Mail Delivery System (Resend/SendGrid Alternative)
- **SMTP and Mail API**: Send transactional messages from hosted web apps or external services. Actual delivery depends on server reputation, provider limits, and network policy.
- **Custom Sending Domains**: Add your domains with automatic 2048-bit RSA DKIM keypair generation, live DNS verification (SPF, DKIM, DMARC, MX), and one-click copyable DNS records.
- **Drop-in Resend-Compatible REST API**: Full compatibility with `POST /api/v1/emails` and `POST /api/mail/send` using `Authorization: Bearer kh_mail_live_...`.
- **Embedded RFC-Compliant SMTP Server**: Standard SMTP submission on port `25` and `587` with Mail API Key authentication.
- **Full Delivery Outbox & Logs**: Comprehensive delivery tracking, search, status filtering (`SENT`, `QUEUED`, `FAILED`), and test email modal.

> [!IMPORTANT]
> **Hosting & Port 25 Network Requirement**:  
> Delivering emails directly from your server to external recipient inboxes (such as Google `@gmail.com`, Microsoft `@outlook.com`, and Yahoo) strictly requires **outbound TCP Port 25** to be unblocked on your VPS by your hosting provider.
> 
> * **If your VPS provider allows outbound Port 25**: You can send unlimited emails directly to all external inboxes with zero third-party dependencies.
> * **If your VPS provider blocks Port 25** (e.g. HidenCloud, Hetzner, AWS, DigitalOcean default anti-spam policies): Direct outbound delivery to external inboxes will be blocked by your host's network router. In this case, you must request an unblock from your host or configure an upstream relay (`UPSTREAM_SMTP_HOST`) over open alternative ports like `2525` or `2587`.

### 9. 🤖 AI Deploy Assistant (NVIDIA NIM)
- **Context-Aware & Expandable Chat Drawer**: Floating AI assistant across the dashboard with GitHub-flavored Markdown rendering, quick-action prompts per tab, and an expandable view.
- **AI Repo Auto-Analyze & Faster-Deploy Optimizer**: Directly inside the Create Project wizard, inspects the user's GitHub repository to auto-fill framework, port, install/build/start commands, and suggest optimizations (`.dockerignore`, `npm ci`, `npx prisma generate`, Next.js `standalone`).
- **Full Platform Toolset**: Can list/inspect projects, create & deploy websites, update project env vars, attach custom domains, provision PostgreSQL/MySQL/Redis/MongoDB databases, create S3 buckets, create & invoke Edge Functions, and configure Mail domains.
- **Strict Tenant Isolation & Guardrails**: Enforces `JwtAuthGuard`, `RbacService`, and `PlanLimitsService` on every tool call so each user can only access their own workspace, asks clarifying questions when details are missing, and blocks prompt-injection/malicious requests.

---

## 🧪 Testing, CI & Automated Dependency Updates

- **Backend Unit Tests (Jest)**:
  ```bash
  cd backend && npx prisma generate && npm test
  ```
  Covers **10 test suites (92 tests)** across authentication and RBAC, projects and deployments, database integrations, edge functions, S3 storage, mail, plan limits, DDoS guard, networking, and AI assistant guardrails.
- **Automated CI & Dependabot**: GitHub Actions (`.github/workflows/ci.yml`) runs Jest unit tests, NestJS/Next.js builds, and Docker image verification on every PR and push, while `.github/dependabot.yml` manages grouped weekly dependency updates.

---

## 🚑 Disaster Recovery & Migration Guide

If your VPS ever crashes, is destroyed, or you wish to migrate to a new hosting provider, Cirrus makes restoration effortless.

### Option 1: 1-Command Restore on a Fresh VPS
On your replacement Ubuntu/Debian server:
```bash
curl -fsSL https://raw.githubusercontent.com/polikeybhuvan/Cirrus/main/restore.sh | bash
```
The wizard will:
1. Automatically install Docker & Compose.
2. Fetch your encrypted snapshot from your **Private GitHub Repo**, **Cloudflare R2/S3**, or a local file.
3. Prompt for your `BACKUP_ENCRYPTION_KEY` to decrypt the snapshot.
4. Restore the backed-up SQLite database, MinIO files, SSL certificates, and `.env`.
5. Pull pre-built GHCR images and launch the cluster!

### Option 2: CLI On-Demand Snapshot
To create an encrypted snapshot from the command line on your active server:
```bash
sudo ./backup.sh
```

---

## ⚙️ Environment Configuration Reference

| Variable | Description | Default / Example |
| :--- | :--- | :--- |
| `BASE_DOMAIN` | Root domain for routing and SSL certificates | `yourdomain.com` |
| `ACME_EMAIL` | Email address registered with Let's Encrypt | `admin@yourdomain.com` |
| `ADMIN_API_KEY` | Secret bearer token for admin API endpoints | *(Generate strong random string)* |
| `JWT_SECRET` | Secret used to sign access and refresh tokens | *(Generate a unique 32-byte secret)* |
| `ADMIN_PASSWORD` | Embedded SMTP service credential | *(Generate a unique 32-byte secret)* |
| `BACKUP_ENCRYPTION_KEY` | Master AES-256 key for encrypting backup snapshots | *(Generate strong 32-byte string)* |
| `POSTGRES_PASSWORD` | Internal platform PostgreSQL password | *(Generate a unique 32-byte secret)* |
| `MYSQL_ROOT_PASSWORD` | Internal platform MySQL root password | *(Generate a unique 32-byte secret)* |
| `MYSQL_PASSWORD` | Internal platform MySQL user password | *(Generate a unique 32-byte secret)* |
| `MONGO_PASSWORD` | Internal platform MongoDB password | *(Generate a unique 32-byte secret)* |
| `BACKUP_GITHUB_REPO` | Optional: Private GitHub backup target repo | `your-username/my-cirrus-backups` |
| `BACKUP_GITHUB_TOKEN` | Optional: GitHub Personal Access Token (PAT) | `ghp_...` |
| `BACKUP_S3_ENDPOINT` | Optional: Cloudflare R2 or AWS S3 endpoint URL | `https://<id>.r2.cloudflarestorage.com` |
| `BACKUP_S3_BUCKET` | Optional: Remote S3 backup bucket name | `my-cirrus-backups` |
| `MINIO_ROOT_USER` | S3 storage administrator username | `cirrusroot` |
| `MINIO_ROOT_PASSWORD` | S3 storage administrator password | *(Generate strong random string)* |
| `STORAGE_SECRET_KEY` | MinIO service account secret | *(Generate a unique 32-byte secret)* |
| `GOOGLE_CLIENT_ID` | Google OAuth Client ID for dashboard authentication | `*.apps.googleusercontent.com` |
| `GOOGLE_CLIENT_SECRET`| Google OAuth Client Secret | `GOCSPX-...` |
| `GITHUB_APP_ID` | GitHub App ID for GitOps deployments | `123456` |
| `GITHUB_APP_PRIVATE_KEY`| GitHub App PEM private key (newlines as `\n`) | `"-----BEGIN RSA...-----"` |
| `GITHUB_APP_WEBHOOK_SECRET` | Secret for verifying GitHub webhook HMAC signatures | `your_webhook_secret` |
| `DDOS_GLOBAL_LIMIT` | Global requests per minute before rate-limiting | `200` |
| `DDOS_API_LIMIT` | API requests per minute before rate-limiting | `60` |
| `DDOS_BAN_THRESHOLD` | Violations before IP auto-ban is enforced | `5` |
| `DDOS_BAN_TTL_SECONDS` | Duration in seconds for temporary IP bans | `3600` |
| `MONGO_USER` | MongoDB root username | `cirrususer` |
| `MONGO_PASSWORD` | MongoDB root password | *(Generate strong random string)* |
| `NVIDIA_NIM_API_KEY` | NVIDIA NIM API key for AI Deploy Assistant | `nvapi-...` |
| `NVIDIA_NIM_BASE_URL` | NVIDIA NIM OpenAI-compatible base URL | `https://integrate.api.nvidia.com/v1` |
| `NVIDIA_NIM_MODEL` | Model used by the AI Deploy Assistant | `meta/llama-3.1-70b-instruct` |

For a manual production deployment, copy `.env.example` to `.env` and generate each required secret independently (for example, `openssl rand -hex 32`). Production startup refuses missing or weak platform secrets. The platform's PostgreSQL, MySQL, MongoDB, and Redis containers are private to the Compose network; user managed database instances are provisioned separately.

---

## 🌐 Platform Endpoints Reference

Once deployed with your `BASE_DOMAIN`, the following endpoints are automatically routed with SSL certificates:

| Endpoint | Subdomain | Purpose |
| :--- | :--- | :--- |
| **Control Plane** | `https://cloud.yourdomain.com` | Next.js 16 Web Dashboard & Project Workspace |
| **Auth Hub** | `https://auth.yourdomain.com` | Dedicated OAuth Gateway & Session Router |
| **Backend API** | `https://api.yourdomain.com` | NestJS REST API & GitHub Webhook Receiver |
| **Object Storage** | `https://storage.yourdomain.com` | S3 Gateway & Media Streaming CDN |
| **Mail API**| `https://mail.yourdomain.com` | REST email delivery API over HTTPS |
| **Admin Console** | `https://admin.yourdomain.com` | Platform Administration, Logs, & Security Metrics |
| **User Deployments**| `https://<project-slug>.yourdomain.com` | Deployed user web applications |

---

## 📄 License & Community

- **License**: Released under the [MIT License](LICENSE).
- **Code of Conduct**: See [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
- **Contributing**: See [CONTRIBUTING.md](CONTRIBUTING.md) and our [Pull Request](.github/PULL_REQUEST_TEMPLATE.md) / [Issue](.github/ISSUE_TEMPLATE/config.yml) templates.
- **Security Policy**: Report vulnerabilities privately via [SECURITY.md](SECURITY.md).
- **Accessibility**: See [ACCESSIBILITY.md](ACCESSIBILITY.md).
- **Repository**: [https://github.com/polikeybhuvan/Cirrus](https://github.com/polikeybhuvan/Cirrus)

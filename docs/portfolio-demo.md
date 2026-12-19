# Cirrus Portfolio Demo

**Project:** Cirrus — by Polikey Bhuvan
**Repository:** [polikeybhuvan/Cirrus](https://github.com/polikeybhuvan/Cirrus)

## What to show

Cirrus is a self-hosted cloud control plane built with Next.js, React, NestJS, Prisma, Docker, Traefik, Redis, and MinIO. Its web deployment flow checks out a Git repository, builds an app image, starts a container, and routes a project hostname through Traefik.

## Reproduce the local deployment demo

Requirements: Docker Desktop or Docker Engine with Docker Compose, Git, and a free local port 80.

1. Start Cirrus from the repository root:

   ```bash
   docker compose up --build -d
   ```

2. Open the dashboard at `http://localhost:3001` and create or sign in to a local account. Local OAuth is optional; configure provider credentials in `.env` if you want to demonstrate it.
3. Create a project from the public repository `heroku/nodejs-getting-started`, branch `main`. Set the app port to `5006`.
4. Start a deployment and inspect its build and startup logs in Cirrus.
5. Open the project URL shown in the dashboard, normally `http://<project-slug>.localhost`. Confirm the Node.js Getting Started page loads.

This flow was exercised locally: the deployment reached `READY` and the application route returned HTTP 200. The temporary test deployment was removed afterward. It is a local demo, not a persistent public demo URL.

## Verification performed

- Backend: Prisma client generation, NestJS build, 10 Jest suites / 92 tests, and `npm audit --audit-level=low`.
- Frontend: ESLint (0 errors; 316 warnings), TypeScript check, production build, and `npm audit --audit-level=low`.
- Operations: development and production Compose configuration, Bash syntax for installer/maintenance scripts, and isolated volume-permission setup.

## Resume bullet ideas

- Built Cirrus, a self-hosted cloud deployment control plane using Next.js, NestJS, Docker BuildKit, and Traefik to build containerized web apps from GitHub repositories and route project hostnames.
- Implemented OAuth-based account flows, team workspaces, role-based access control, deployment status/logging, and integrations for databases and S3-compatible object storage.
- Added Compose-based local infrastructure and operational tooling for installation, encrypted snapshots, recovery, and service-specific data permissions; validated backend behavior with 92 automated tests and a real container deployment.

Keep the last bullet accurate to the current deployment target: public VPS hosting and production OAuth redirects have not yet been configured or verified.

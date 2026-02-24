# VEER - Official Author Website

The official website for **VEER**, a memoir by **Samuel Bonney, PharmD**. A story of immigration, perseverance, and the pursuit of dreams from Ghana to America.

This is a static website served via Docker (nginx:alpine) and deployed to AWS EC2 with a fully automated CI/CD pipeline using GitHub Actions and Trivy vulnerability scanning.

---

## Table of Contents

- [Project Overview](#project-overview)
- [Project Structure](#project-structure)
- [Prerequisites](#prerequisites)
- [Local Development](#local-development)
- [CI/CD Pipeline](#cicd-pipeline)
- [GitHub Secrets Setup](#github-secrets-setup)
- [Trivy Vulnerability Scanning](#trivy-vulnerability-scanning)
- [Manual Deployment](#manual-deployment)
- [Troubleshooting](#troubleshooting)

---

## Project Overview

| Component        | Technology                |
|------------------|---------------------------|
| Frontend         | HTML5, CSS3, JavaScript   |
| Web Server       | nginx:alpine (Docker)     |
| Containerization | Docker & Docker Compose   |
| Registry         | Docker Hub                |
| CI/CD            | GitHub Actions            |
| Security Scan    | Trivy (Aqua Security)     |
| Hosting          | AWS EC2 (us-east-2)       |
| OS (EC2)         | Ubuntu 24.04              |

---

## Project Structure

```
Authors-Website/
├── .github/
│   └── workflows/
│       └── ci-cd.yml          # GitHub Actions CI/CD pipeline
├── images/
│   ├── author-photo.jpg       # Author headshot
│   ├── veer-cover.png         # Book cover image
│   ├── veer-book-cover.png    # Full book cover
│   └── promo-full.png         # Promotional image
├── .gitignore                 # Git ignore rules
├── Dockerfile                 # Docker build configuration
├── docker-compose.yml         # Docker Compose orchestration
├── deploy-ec2.sh              # EC2 provisioning script
├── index.html                 # Main website page
├── styles.css                 # Stylesheet
├── script.js                  # JavaScript functionality
├── nginx.conf                 # Custom nginx configuration
├── DEPLOYMENT.md              # Detailed deployment guide
├── SETUP-IMAGES.md            # Image setup instructions
└── README.md                  # This file
```

---

## Prerequisites

Before getting started, ensure you have the following installed:

- **Docker** (v20.10 or later) - [Install Docker](https://docs.docker.com/get-docker/)
- **Docker Compose** (v2.0 or later) - Included with Docker Desktop
- **Git** - [Install Git](https://git-scm.com/downloads)
- **AWS CLI** (for deployment) - [Install AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html)
- **Docker Hub account** - [Sign up at Docker Hub](https://hub.docker.com/signup)
- **A GitHub account** with access to this repository

---

## Local Development

### Quick Start

1. **Clone the repository:**
   ```bash
   git clone https://github.com/<your-username>/Authors-Website.git
   cd Authors-Website
   ```

2. **Build and run with Docker Compose:**
   ```bash
   docker-compose up -d --build
   ```

3. **Open your browser:**
   ```
   http://localhost
   ```

### Useful Docker Commands

```bash
# View container status
docker-compose ps

# View container logs
docker-compose logs -f

# Stop the container
docker-compose down

# Rebuild after making changes
docker-compose up -d --build
```

### Without Docker

You can also open `index.html` directly in a web browser for a basic preview. Note that some features may behave differently without the nginx server (e.g., routing, gzip, caching headers).

---

## CI/CD Pipeline

The GitHub Actions workflow (`.github/workflows/ci-cd.yml`) automates building, scanning, and deploying the website.

### Pipeline Triggers

| Trigger                    | CI (Build & Scan) | Publish (Docker Hub) | CD (Deploy to EC2) |
|----------------------------|:------------------:|:--------------------:|:------------------:|
| Push to `main`             | Yes                | Yes                  | Yes                |
| Pull request to `main`     | Yes                | No                   | No                 |

### Pipeline Flow

```
Push to main / Pull Request
         │
         ▼
┌──────────────────────────────────────┐
│             CI Job                   │
│                                      │
│  1. Checkout code                    │
│  2. Build Docker image               │
│  3. Trivy image vulnerability scan   │
│     (fails on HIGH/CRITICAL)         │
│  4. Trivy config/IaC scan            │
│     (informational, does not fail)   │
│  5. Upload scan results as artifacts │
│  6. Smoke test (run container, curl) │
└──────────────┬───────────────────────┘
               │ (only on push to main)
               ▼
┌──────────────────────────────────────┐
│          Publish Job                 │
│                                      │
│  1. Checkout code                    │
│  2. Log in to Docker Hub             │
│  3. Build image with Buildx          │
│  4. Push with tags: latest + sha     │
└──────────────┬───────────────────────┘
               │
               ▼
┌──────────────────────────────────────┐
│          Deploy Job                  │
│                                      │
│  1. Configure SSH key                │
│  2. SSH into EC2:                    │
│     - docker pull from Docker Hub    │
│     - Stop old container             │
│     - Run new container              │
│  3. HTTP health check verification   │
│  4. Cleanup SSH key                  │
└──────────────────────────────────────┘
```

### Viewing Scan Results

After any pipeline run:

1. Go to the **Actions** tab in your GitHub repository
2. Click on the completed workflow run
3. Scroll to **Artifacts** and download **trivy-scan-results**
4. The artifact contains:
   - `trivy-image-results.txt` - Human-readable image vulnerability report
   - `trivy-image-results.sarif` - Machine-readable image scan (SARIF format)
   - `trivy-config-results.txt` - Human-readable Dockerfile/docker-compose misconfiguration report
   - `trivy-config-results.sarif` - Machine-readable config scan (SARIF format)

---

## GitHub Secrets Setup

The pipeline requires five GitHub Secrets for Docker Hub publishing and EC2 deployment. Follow these steps to configure them:

### Step 1: Navigate to Repository Secrets

1. Go to your GitHub repository
2. Click **Settings** (top menu bar)
3. In the left sidebar, click **Secrets and variables** > **Actions**
4. Click **New repository secret**

### Step 2: Add Required Secrets

Add each of the following secrets:

**Docker Hub Secrets (for image publishing):**

| Secret Name          | Description                                  | Example Value        |
|----------------------|----------------------------------------------|----------------------|
| `DOCKERHUB_USERNAME` | Your Docker Hub username                     | `samuelb`            |
| `DOCKERHUB_TOKEN`    | Docker Hub access token (not your password)  | `dckr_pat_abc123...` |

**AWS EC2 Secrets (for deployment):**

| Secret Name      | Description                                       | Example Value             |
|------------------|---------------------------------------------------|---------------------------|
| `EC2_HOST`       | Public IP address or DNS name of your EC2 instance | `3.15.42.100`            |
| `EC2_SSH_KEY`    | Full contents of your `.pem` private key file      | *(see below)*            |
| `EC2_USERNAME`   | SSH username for the EC2 instance                  | `ubuntu`                 |

### How to Create a Docker Hub Access Token

1. Log in to [Docker Hub](https://hub.docker.com/)
2. Click your profile icon (top-right) > **Account Settings**
3. Go to **Personal access tokens** > **Generate new token**
4. Give it a description (e.g., `github-actions-deploy`)
5. Set permissions to **Read & Write**
6. Click **Generate** and copy the token
7. Paste it as the `DOCKERHUB_TOKEN` secret in GitHub

### How to Get the SSH Key Value

```bash
# Display the key contents - copy the ENTIRE output
cat author-website-key.pem
```

Copy **everything** from `-----BEGIN RSA PRIVATE KEY-----` through `-----END RSA PRIVATE KEY-----` (including those lines) and paste it as the value for `EC2_SSH_KEY`.

### Security Notes

- **Never commit `.pem` files** to the repository. The `.gitignore` file prevents this.
- Use a Docker Hub **access token**, not your password, for the `DOCKERHUB_TOKEN` secret.
- GitHub Secrets are encrypted at rest and only exposed to workflow runs.
- The SSH key is written to the runner temporarily and cleaned up after each deployment.

### Docker Hub Image Location

Once the pipeline runs, your image will be available at:
```
docker pull <your-dockerhub-username>/veer-author-website:latest
```

Each push to `main` also creates a commit-specific tag:
```
docker pull <your-dockerhub-username>/veer-author-website:<commit-sha>
```

---

## Trivy Vulnerability Scanning

[Trivy](https://trivy.dev/) is an open-source security scanner by Aqua Security. This pipeline uses it for two types of scans:

### 1. Image Vulnerability Scan

Scans the built Docker image (`nginx:alpine` base + website files) for known CVEs (Common Vulnerabilities and Exposures) in:

- Alpine Linux OS packages
- nginx binaries and libraries

**Configuration:**

| Setting           | Value              | Reason                                             |
|-------------------|--------------------|-----------------------------------------------------|
| Severity          | HIGH, CRITICAL     | Filters out LOW and MEDIUM noise                    |
| `ignore-unfixed`  | true               | Skips CVEs with no available patch                  |
| `exit-code`       | 1                  | **Fails the pipeline** if actionable vulns are found |

### 2. Config/IaC Misconfiguration Scan

Scans `Dockerfile` and `docker-compose.yml` for security misconfigurations and Docker best practices violations, such as:

- Running containers as root
- Missing health checks
- Exposed secrets in build files
- Insecure configuration patterns

**Configuration:**

| Setting      | Value          | Reason                                                  |
|--------------|----------------|---------------------------------------------------------|
| Severity     | HIGH, CRITICAL | Filters out LOW and MEDIUM noise                        |
| `exit-code`  | 0              | **Informational only** - does not fail the pipeline     |

> The config scan is informational because some findings (e.g., nginx running as root) are expected and required for the container to function correctly.

### What to Do When Trivy Fails the Pipeline

1. Go to the **Actions** tab and click the failed workflow run
2. Download the **trivy-scan-results** artifact
3. Open `trivy-image-results.txt` to see vulnerability details
4. Common fixes:

   **Update the base image** - pin to a newer nginx tag:
   ```dockerfile
   # In Dockerfile, change:
   FROM nginx:alpine
   # To a specific patched version, e.g.:
   FROM nginx:1.27-alpine
   ```

   **Upgrade Alpine packages** - add to your Dockerfile before the COPY lines:
   ```dockerfile
   RUN apk update && apk upgrade --no-cache
   ```

5. Commit the fix and push - the pipeline will re-run automatically

### Running Trivy Locally

You can run Trivy scans on your local machine before pushing:

```bash
# Install Trivy (macOS)
brew install trivy

# Install Trivy (Linux)
sudo apt-get install -y trivy

# Build the Docker image
docker build -t veer-author-website .

# Scan the image for vulnerabilities
trivy image --severity HIGH,CRITICAL --ignore-unfixed veer-author-website

# Scan Dockerfile & docker-compose.yml for misconfigurations
trivy config .
```

---

## Manual Deployment

If you need to deploy without the CI/CD pipeline, see the full guide in [DEPLOYMENT.md](DEPLOYMENT.md).

### Quick Manual Deploy

```bash
# 1. Provision EC2 instance (first time only)
chmod +x deploy-ec2.sh
./deploy-ec2.sh

# 2. Wait 2-3 minutes for initialization, then copy files
rsync -avz --exclude '.git' --exclude '*.pem' \
  -e "ssh -i author-website-key.pem" \
  ./ ubuntu@<PUBLIC_IP>:/home/ubuntu/author-website/

# 3. SSH in and start Docker
ssh -i author-website-key.pem ubuntu@<PUBLIC_IP>
cd ~/author-website
sudo docker compose up -d --build

# 4. Access at http://<PUBLIC_IP>
```

---

## Troubleshooting

### Pipeline fails on Trivy image scan
The image has HIGH or CRITICAL vulnerabilities with available fixes. Update the base image or add `RUN apk update && apk upgrade --no-cache` to the Dockerfile. See [What to Do When Trivy Fails](#what-to-do-when-trivy-fails-the-pipeline).

### Pipeline fails on Docker Hub publish
- Verify `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` secrets are set correctly
- Ensure your Docker Hub access token has **Read & Write** permissions
- Check that the token has not expired in Docker Hub > Account Settings > Security

### Pipeline fails on Docker build
Verify all files referenced in the Dockerfile exist: `index.html`, `styles.css`, `script.js`, `images/`, `nginx.conf`.

### Deployment fails with SSH error
- Verify the `EC2_HOST` secret is set to the correct public IP and the instance is running
- Verify `EC2_SSH_KEY` contains the **complete** private key (including `-----BEGIN/END-----` lines)
- Verify the EC2 security group allows SSH (port 22) inbound from `0.0.0.0/0`

### Website not accessible after deployment
- Check the EC2 security group allows HTTP (port 80) inbound
- SSH into the instance and check container status: `sudo docker compose ps`
- Check container logs: `sudo docker compose logs`

### Health check fails in pipeline but site works manually
The health check runs 15 seconds after deployment. If the instance is slow to start, increase the sleep duration in the workflow or verify manually with `curl http://<EC2_HOST>/`.

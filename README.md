# Kanban Dashboard — CI/CD with Jenkins and Docker on AWS

## Project Overview

This project demonstrates an end-to-end CI/CD pipeline for deploying a React and TypeScript Kanban Task Manager using Jenkins, Docker, Docker Hub, and AWS EC2.

The pipeline automatically checks out the source code, installs dependencies, runs linting and production build, builds a Docker image, scans the image using Trivy, pushes it to Docker Hub, and deploys the container on EC2.

## Technology Stack

- React
- TypeScript
- Vite
- Node.js and npm
- Docker
- Nginx
- Jenkins
- AWS EC2
- Docker Hub
- Trivy

## Architecture

Developer pushes code to GitHub.

Jenkins on AWS EC2 executes the pipeline:

1. Checkout source code from GitHub.
2. Install dependencies using `npm ci`.
3. Run ESLint.
4. Build the production application.
5. Build the Docker image.
6. Scan the image using Trivy.
7. Push the versioned image to Docker Hub.
8. Deploy the container on EC2.
9. Verify application health.

The application is served by an unprivileged Nginx container.

## Docker Image

Docker Hub repository:

https://hub.docker.com/r/anitabhujbal/kanban-dashboard

Successful pipeline image:

`anitabhujbal/kanban-dashboard:2-3ef0188`

The image tag contains the Jenkins build number and short Git commit SHA.

## Jenkins Pipeline

Jenkins Pipeline stages:

- Checkout Source
- Install Dependencies
- Lint
- Build Application
- Build Docker Image
- Security Scan - Trivy
- Push to Docker Hub
- Deploy to EC2
- Health Check

Jenkins credentials are stored in the Jenkins Credentials store and are not hardcoded in the Jenkinsfile.

## Security

- Docker image uses an unprivileged Nginx runtime.
- Trivy scans the Docker image for HIGH and CRITICAL vulnerabilities.
- The successful pipeline scan reported zero HIGH and CRITICAL vulnerabilities in the scanned image.
- Docker Hub credentials are managed through Jenkins credentials.
- Jenkins access is restricted through the EC2 Security Group.

## Application Data

The application stores Kanban tasks in browser `localStorage` using the key `kanbanTasksV1`.

It is a frontend application and does not use a backend database.

## Run Locally

Install dependencies:

```bash
npm ci
```

Run lint:

```bash
npm run lint
```

Build the application:

```bash
npm run build
```

Start the development server:

```bash
npm run dev
```

## Docker Deployment

Build the Docker image:

```bash
docker build -t kanban-dashboard:latest .
```

Run the container:

```bash
docker run -d \
  --name kanban-dashboard \
  -p 8081:8080 \
  kanban-dashboard:latest
```

Open:

`http://localhost:8081`

## Verification

The Jenkins pipeline completed successfully for Build #2.

The application container was deployed and passed its Docker health check and HTTP verification.
GitHub webhook integration: configured for automatic push-triggered Jenkins builds.


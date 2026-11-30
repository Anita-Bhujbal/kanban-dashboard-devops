# Application Setup

## Application Details
- Application: Kanban Task Manager
- Framework: React
- Language: TypeScript
- Build tool: Vite
- Repository: kanban-dashboard

## Dependencies
- Installed using: npm ci
- Dependency file: package-lock.json

## Local Configuration
- Development port: 5173
- Start command: npm run dev
- Production build command: npm run build
- Lint command: npm run lint

## Environment Variables
No Vite environment variables were identified in the source inspection.

## Data Storage
The application stores task data in browser localStorage.
Storage key: kanbanTasksV1

## Verification
- Application loaded successfully in browser.
- Task creation was tested.
- Task remained after browser refresh.
- Production build completed successfully.
- ESLint completed successfully.

## Deployment
The production build generates static files in the dist directory.
These files can be served by an Nginx Docker container.

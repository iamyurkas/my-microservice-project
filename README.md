# My Microservice Project

Educational repository for the DevOps CI/CD course.

## Lesson 4: Dockerized Django Application

This project demonstrates a three-service application
architecture using Docker Compose.

### Technologies

- Python 3.12
- Django 5.2
- PostgreSQL 16
- Nginx
- Gunicorn
- Docker and Docker Compose

### Architecture

Browser -> Nginx (port 80) -> Django (port 8000)
                                 |
                                 v
                         PostgreSQL (port 5432)

### Project Structure

- app/ - Django application and Dockerfile
- nginx/nginx.conf - Nginx reverse proxy configuration
- docker-compose.yml - Docker Compose services
- .env.example - Environment variable template

### Getting Started

1. Clone the repository:

   git clone https://github.com/iamyurkas/my-microservice-project.git
   cd my-microservice-project
   git switch lesson-4

2. Create the environment file:

   cp .env.example .env

3. Replace the placeholder values for POSTGRES_PASSWORD
   and DJANGO_SECRET_KEY with secure random values.

4. Build and start the containers:

   docker compose up -d --build

5. Open the application:

   http://localhost

### Verification

Check running containers:

   docker compose ps

Check the HTTP response:

   curl -I http://localhost

Check Django database connectivity:

   docker compose exec web python manage.py check --database default

Check PostgreSQL tables:

   docker compose exec db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "\dt"'

### Stop the Application

   docker compose down

PostgreSQL data is stored in a persistent Docker volume.

### Services

- web: Django application served by Gunicorn.
- db: PostgreSQL database with persistent storage.
- nginx: Reverse proxy listening on port 80.

Database migrations run automatically when the Django
container starts.

### Security

Secrets are stored in .env, which is excluded from Git.

The configuration uses Django DEBUG mode for local
development only. It is not intended for production.

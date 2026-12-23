
# Stage 1: React frontend build
FROM node:20-alpine AS frontend

WORKDIR /app/frontend

COPY mynotes/package.json mynotes/package-lock.json ./
RUN npm ci

COPY mynotes/ ./
RUN npm run build

# Stage 2: Django backend
FROM python:3.9-slim

WORKDIR /app/backend

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

# Install dependencies
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

# Copy Django source code
COPY . .

# Copy React production build
COPY --from=frontend /app/frontend/build ./mynotes/build

EXPOSE 8000

# Run migrations and start Gunicorn
CMD ["sh", "-c", "python manage.py migrate && gunicorn notesapp.wsgi:application --bind 0.0.0.0:8000"]


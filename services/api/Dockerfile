# Container image for the M2 API. Build only; not deployed.
FROM python:3.13-slim
WORKDIR /app
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app ./app
COPY ../../content/fixtures /content/fixtures
ENV CONTENT_FIXTURE=/content/fixtures/master_french_demo_pack.json APP_ENV=production
EXPOSE 8000
CMD ["uvicorn", "app.main:create_app", "--factory", "--host", "0.0.0.0", "--port", "8000"]

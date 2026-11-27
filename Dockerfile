FROM python:3.14-slim

LABEL authors="mayyer"

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PYTHONPATH=/src/src

WORKDIR /src

COPY requirements.txt ./
RUN pip install -r requirements.txt

COPY src/ ./src/
COPY migrations/ ./migrations/
COPY alembic.ini ./

EXPOSE 8000

CMD ["sh", "-c", "alembic upgrade head && uvicorn main:app --host 0.0.0.0 --port ${PORT:-8000}"]

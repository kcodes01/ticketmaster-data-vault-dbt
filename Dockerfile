FROM python:3.11-slim

WORKDIR /app

# system dependencies (important for dbt + pandas)
RUN apt-get update && apt-get install -y \
    build-essential \
    curl \
    && rm -rf /var/lib/apt/lists/*

# install python deps
COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

COPY . .

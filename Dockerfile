FROM python:3.11-slim-trixie

LABEL maintainer="Vincent Desmouceaux"
LABEL description="Kerosene Flight Optimizator"

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    MPLBACKEND=Agg \
    MPLCONFIGDIR=/tmp/matplotlib \
    OMP_NUM_THREADS=1 \
    OPENBLAS_NUM_THREADS=1

WORKDIR /app

# Security patches
RUN apt-get update \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*

# Secure Python packaging tools
RUN python -m pip install --no-cache-dir --upgrade \
    pip "setuptools>=78.1.1" wheel

# Production dependencies
COPY requirements.txt .

RUN python -m pip install --no-cache-dir -r requirements.txt \
    && python -m pip install --upgrade "setuptools>=78.1.1" \
    && python -m pip check

# Remove pip from production runtime
RUN python -m pip uninstall -y pip

# Non-root runtime
RUN groupadd --system appgroup \
    && useradd --system --gid appgroup --create-home appuser

COPY --chown=appuser:appgroup src/ ./src/

WORKDIR /app/src

USER appuser

EXPOSE 10000

CMD ["sh", "-c", "exec gunicorn --workers 1 --worker-class gthread --threads 4 --timeout 120 --bind 0.0.0.0:${PORT:-10000} app_web:app"]

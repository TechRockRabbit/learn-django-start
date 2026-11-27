FROM python:3.13-slim AS base

ARG UID=1000
ARG GID=1000

RUN groupadd -g ${GID} app && useradd -m -u ${UID} -g ${GID} app

WORKDIR /app
COPY requirements.txt .

RUN pip install -r requirements.txt

USER app

CMD ["python", "manage.py", "runserver", "0.0.0.0:8000"]

FROM base AS dev

USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends git openssh-client \
 && rm -rf /var/lib/apt/lists/*
USER app

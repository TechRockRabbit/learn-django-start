FROM python:3.13-slim

ARG UID=1000
ARG GID=1000

RUN groupadd -g ${GID} app && useradd -m -u ${UID} -g ${GID} app

WORKDIR /app
COPY requirements.txt .

RUN pip install -r requirements.txt

USER app

CMD ["python", "manage.py", "runserver", "0.0.0.0:8000"]

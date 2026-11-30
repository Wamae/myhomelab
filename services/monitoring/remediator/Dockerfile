FROM python:3.13-slim-trixie
RUN apt-get update \
 && apt-get install -y --no-install-recommends openssh-client \
 && rm -rf /var/lib/apt/lists/*
COPY remediator.py /app/remediator.py
USER nobody
CMD ["python", "-u", "/app/remediator.py"]

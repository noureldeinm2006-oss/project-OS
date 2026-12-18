FROM python:3.12-slim-bookworm
WORKDIR /app
RUN set -e; for tool in bash awk sha256sum df sort comm tail; do command -v "$tool"; done
COPY common.sh config.env ./
COPY brain/ brain/
COPY collector/ collector/
COPY guard/ guard/
COPY web/ web/
RUN mkdir -p data/collector data/brain watch
USER 1000:1000
CMD ["python3","-B","web/server.py"]

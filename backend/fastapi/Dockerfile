FROM python:3.12-slim

# Fail fast and keep logs unbuffered so container output is useful.
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

COPY fastapi/requirements.txt ./requirements.txt
RUN pip install --no-cache-dir -r requirements.txt

COPY fastapi/ ./
COPY database/ /database/

# Run as an unprivileged user; nothing here needs root at run time.
RUN useradd --system --create-home --uid 10001 appuser \
 && chown -R appuser:appuser /app /database
USER appuser

EXPOSE 8000

# Compose waits on this before starting dependants.
HEALTHCHECK --interval=30s --timeout=5s --start-period=40s --retries=3 \
  CMD python -c "import urllib.request,sys; sys.exit(0 if urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=4).status == 200 else 1)"

# --proxy-headers so client addresses survive a reverse proxy; the passkey
# rate limiter keys on request.client.host and would otherwise see the proxy.
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000", "--proxy-headers", "--forwarded-allow-ips", "*"]

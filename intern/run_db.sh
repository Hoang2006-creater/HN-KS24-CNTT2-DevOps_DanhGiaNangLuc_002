#!/bin/sh
# Mục 4.1.3 – chạy PostgreSQL bằng image có sẵn. Viết lệnh bên dưới.
# Script phải chạy được nhiều lần liên tiếp mà không lỗi.
cat > intern/run_db.sh <<'SCRIPT'
#!/bin/sh
docker rm -f pg-khuyen-mai 2>/dev/null || true
docker run -d \
  --name pg-khuyen-mai \
  --restart unless-stopped \
  -e POSTGRES_DB=khuyenmai \
  -e POSTGRES_USER=km \
  -e POSTGRES_PASSWORD=km2026 \
  -p 5432:5434 \
  -v pgdata-thu:/var/lib/postgresql/data \
  postgres:16-alpine
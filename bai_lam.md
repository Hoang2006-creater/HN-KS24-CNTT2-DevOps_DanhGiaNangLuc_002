# Bài làm DevOps – ShopLite

Họ tên: Vũ Đức Huy Hoàng
Mã sinh viên: (Điền mã sinh viên của bạn)
Lớp: (Điền tên lớp của bạn)
Repository: https://github.com/Hoang2006-creater/HN-KS24-CNTT2-DevOps_DanhGiaNangLuc_002

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git  - [x] 4.1.2 Nginx  - [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile  - [x] 4.2.2 docker-compose  - [x] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | Container `db` thoát ngay khi khởi động; xem bằng `docker compose -f junior/docker-compose.yml logs db` thấy báo chưa có `POSTGRES_PASSWORD`. | `junior/.env.example` định nghĩa biến `DB_PASSWORD`, nhưng `junior/docker-compose.yml` ở dịch vụ `db` lại đọc `${POSTGRES_PASSWORD}`. | Đổi `POSTGRES_PASSWORD: ${DB_PASSWORD}` trong `junior/docker-compose.yml`. | `cp junior/.env.example junior/.env && docker compose -f junior/docker-compose.yml logs db` |
| 2 | Container `app` lỗi kết nối DB (`UnknownHostException: postgres`); xem bằng `docker compose -f junior/docker-compose.yml logs app`. | Dịch vụ PostgreSQL tên là `db`, nhưng `app` cấu hình `DB_HOST: postgres`. | Sửa thành `DB_HOST: db` trong `junior/docker-compose.yml`. | `docker compose -f junior/docker-compose.yml logs app` và `curl -i http://localhost:8080/actuator/health` (`db` là `UP`) |
| 3 | Container `proxy` crash liên tục (`Restarting`); xem bằng `docker compose -f junior/docker-compose.yml logs proxy` báo `"server" directive is not allowed here in /etc/nginx/nginx.conf:1`. | `junior/nginx/default.conf` chỉ chứa block `server {}`, nhưng lại mount đè lên `/etc/nginx/nginx.conf`. | Sửa mount trong `junior/docker-compose.yml` thành `./nginx/default.conf:/etc/nginx/conf.d/default.conf:ro`. | `docker compose -f junior/docker-compose.yml logs proxy` |
| 4 | `proxy` báo `host not found in upstream "shop-app:8080"` khi khởi động; xem bằng `docker compose -f junior/docker-compose.yml logs proxy`. | `junior/nginx/default.conf` dùng `proxy_pass http://shop-app:8080;`, trong khi tên dịch vụ là `app`. | Đổi thành `proxy_pass http://app:8080;` trong `junior/nginx/default.conf`. | `curl -i http://localhost:8080/api/products` trả HTTP 200 |
| 5 | Khi chạy trên volume trống, `app` khởi động trước khi PostgreSQL kịp khởi tạo nên lỗi kết nối và phải restart; `docker compose ps` chưa hiện trạng thái `healthy`. | `depends_on: - db` chỉ chờ container `db` chạy, chưa chờ Postgres sẵn sàng; thiếu `healthcheck` cho `db` và `app`. | Thêm `healthcheck` (`pg_isready` cho `db`, `wget` `/actuator/health` cho `app`), đặt `depends_on` dùng `condition: service_healthy` cho `app` và `proxy`. Thêm `restart: unless-stopped` cho cả 3 dịch vụ và `mem_limit: 512m` cho `app`. | `docker compose -f junior/docker-compose.yml down -v && docker compose -f junior/docker-compose.yml up -d --build && docker compose -f junior/docker-compose.yml ps` (thấy `db` và `app` đều `healthy`, `app` không restart) |

### Pipeline phát hành (release.yml): lỗi đã sửa

1. **Sai trigger sự kiện**: `on.push.branches: ['release-*']` không chạy khi push tag -> đổi thành `on.push.tags: ['release-*']`.
2. **Thiếu quyền đẩy package lên GHCR**: bổ sung `permissions: contents: read, packages: write` để `GITHUB_TOKEN` có quyền push lên `ghcr.io`.
3. **Sai phiên bản Java**: `java-version: '11'` không build được Spring Boot 3 / Java 17 -> đổi thành `java-version: '17'` và thêm `cache: gradle`.
4. **Sai thư mục chạy Gradle**: `./gradlew test` chạy ở root repo không có `gradlew` -> thêm `working-directory: app` và dùng `./gradlew test --no-daemon`.
5. **Sai Docker build context**: `context: .` không có `Dockerfile` ở root -> đổi thành `context: ./app`.
6. **Tên repository owner viết hoa**: `Hoang2006-creater` có chữ hoa khiến tag `ghcr.io/...` không hợp lệ -> thêm bước chuyển `${{ github.repository_owner }}` sang chữ thường (`tr '[:upper:]' '[:lower:]'`).
7. **Phần nâng cao (Junior+)**:
   - Đảm bảo bước `Test` chạy trước `Build and push` (chỉ đẩy image khi test xanh) và gắn thêm tag `latest`.
   - Thêm `ARG APP_VERSION=dev` / `ENV APP_VERSION=${APP_VERSION}` vào `app/Dockerfile` và truyền `build-args: APP_VERSION=${{ github.ref_name }}` trong `release.yml` để `GET /api/version` trả đúng tên tag (ví dụ `{"version":"release-1"}`).

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Phân tích nguyên nhân hệ thống `junior/` không khởi động được và bổ sung healthcheck, `depends_on` chuẩn. | Chỉ ra 5 lỗi (`POSTGRES_PASSWORD` vs `DB_PASSWORD`, `DB_HOST: postgres` vs `db`, mount sai `/etc/nginx/nginx.conf`, `proxy_pass http://shop-app:8080`, thiếu `healthcheck` và `service_healthy`), thêm `restart: unless-stopped` và `mem_limit: 512m`. | **Giữ** phần sửa cấu hình và healthcheck bằng `pg_isready` / `wget` vì phù hợp với `postgres:16-alpine` và `eclipse-temurin:17-jre-alpine` (không cần cài thêm `curl`); kiểm chứng lại bằng `docker compose up` và `curl`. |
| 2 | Tìm lỗi trong `.github/workflows/release.yml` khi push tag `release-*` lên GHCR và đáp ứng phần nâng cao (`latest`, `/api/version`). | Sửa trigger sang `tags: ['release-*']`, thêm `permissions: packages: write`, đổi JDK 17 + `working-directory: app`, `context: ./app`, lowercase `github.repository_owner`, thêm tag `latest` và `ARG/ENV APP_VERSION` trong `app/Dockerfile`. | **Giữ** toàn bộ vì `github.repository_owner` (`Hoang2006-creater`) có chữ in hoa sẽ lỗi nếu không chuyển sang chữ thường, và `ARG APP_VERSION=dev` giữ nguyên mặc định cũ cho Pha 1 nhưng đáp ứng đúng tag ở Pha 2. |

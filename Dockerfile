FROM ubuntu:24.04 AS build

ARG FLUTTER_VERSION=3.44.9
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl git unzip xz-utils zip libglu1-mesa \
    && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch "${FLUTTER_VERSION}" https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}" CI=true
RUN flutter precache --web
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get --enforce-lockfile
COPY assets assets
COPY lib lib
COPY integration_test integration_test
COPY web web
RUN flutter build web --release --no-pub

FROM nginx:alpine
COPY --from=build /app/build/web /usr/share/nginx/html
COPY deploy/default.conf.template /etc/nginx/templates/default.conf.template
COPY --chmod=755 deploy/15-configure.sh /docker-entrypoint.d/15-configure.sh
ENV PORT=80
EXPOSE 80

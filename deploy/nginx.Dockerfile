# syntax=docker/dockerfile:1

FROM node:24-alpine AS web
WORKDIR /src
RUN npm install -g pnpm@11.27.0
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile
COPY tsconfig.json vite.config.ts ./
COPY web ./web
ARG GIT_COMMIT=unknown
ENV GIT_COMMIT=${GIT_COMMIT}
RUN pnpm exec vp build

FROM nginx:1.28-alpine
# Drop /sbin/swapon (symlink to busybox) so Fly's replace-swapon.sh hook cannot fail.
RUN rm -rf /usr/share/nginx/html/* /etc/nginx/conf.d/* /bin/swapon /sbin/swapon
COPY deploy/nginx/nginx.conf /etc/nginx/nginx.conf
COPY deploy/nginx/security_headers.conf /etc/nginx/security_headers.conf
COPY deploy/nginx/default.conf /etc/nginx/conf.d/default.conf
COPY deploy/nginx/write-origin-token.sh /usr/local/bin/write-origin-token.sh
COPY deploy/nginx/entrypoint.sh /usr/local/bin/nginx-entrypoint.sh
RUN chmod +x /usr/local/bin/write-origin-token.sh /usr/local/bin/nginx-entrypoint.sh
COPY --from=web /src/dist/client /usr/share/nginx/html
EXPOSE 8080
STOPSIGNAL SIGQUIT
HEALTHCHECK --interval=5s --timeout=3s --start-period=2s --retries=10 \
  CMD wget -q -O /dev/null --header="X-Origin-Token: $X_ORIGIN_TOKEN" http://127.0.0.1:8080/ || exit 1
# Cmd, not Entrypoint: Fly's Pilot ignores Entrypoint for containers
# that fly deploy doesn't fill in, and exits with "executable path not specified".
ENTRYPOINT []
CMD ["/usr/local/bin/nginx-entrypoint.sh"]

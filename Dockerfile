FROM oven/bun:alpine AS builder
ENV NODE_ENV=${NODE_ENV:-production}

ENV PGHOST=0.0.0.0
ENV PGPORT=${PGPORT:-5432}
ENV PGUSER=postgres
ENV PGPASSWORD=dot_not_matter
ENV PGSSLMODE=disable

RUN --mount=type=cache,target=/var/cache/apk \
    --mount=type=cache,target=/etc/apk/cache \
  apk add --no-cache binutils

WORKDIR /app/data/
WORKDIR /app/

ADD package.json bun.lock ./
RUN --mount=type=cache,target=/root/.bun/install/cache \
  bun install --frozen-lockfile
COPY . .
RUN bun build --compile --minify --sourcemap index.ts --outfile dist/app

COPY healthcheck.sh /app/healthcheck.sh

WORKDIR /app/
ENTRYPOINT []
CMD ["bun", "run", "start"]
HEALTHCHECK --interval=1m --start-period=10s --start-interval=1s CMD /app/healthcheck.sh

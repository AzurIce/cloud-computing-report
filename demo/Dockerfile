FROM rust:1.83-slim AS builder

WORKDIR /app
COPY Cargo.toml Cargo.lock* ./
COPY src ./src

RUN cargo build --release

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y ca-certificates time && rm -rf /var/lib/apt/lists/*

COPY --from=builder /app/target/release/wasmedge-http-demo /usr/local/bin/app

ENTRYPOINT ["app"]
CMD ["health"]
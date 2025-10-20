#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CERTS_DIR="$ROOT_DIR/certs"
CA_DIR="$CERTS_DIR/ca"

mkdir -p "$CA_DIR" "$CERTS_DIR/broker-1" "$CERTS_DIR/broker-2" "$CERTS_DIR/broker-3"

# 1) Create a simple self-signed CA (valid 5 years)
if [[ ! -f "$CA_DIR/ca.key" ]]; then
  openssl genrsa -out "$CA_DIR/ca.key" 4096
fi
if [[ ! -f "$CA_DIR/ca.crt" ]]; then
  openssl req -x509 -new -nodes -key "$CA_DIR/ca.key" -sha256 -days 1825 \
    -subj "/CN=dev-kafka-ca" \
    -out "$CA_DIR/ca.crt"
fi

generate_broker_cert() {
  local name="$1"; shift
  local dir="$CERTS_DIR/$name"
  local key="$dir/server.key"
  local csr="$dir/server.csr"
  local crt="$dir/server.crt"
  local ext="$dir/openssl-ext.cnf"

  mkdir -p "$dir"
  if [[ ! -f "$key" ]]; then
    openssl genrsa -out "$key" 2048
  fi

  cat > "$ext" <<EOF
basicConstraints=CA:FALSE
keyUsage = digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = @alt_names

[alt_names]
DNS.1 = $name
DNS.2 = localhost
EOF

  openssl req -new -key "$key" -out "$csr" -subj "/CN=$name"
  openssl x509 -req -in "$csr" -CA "$CA_DIR/ca.crt" -CAkey "$CA_DIR/ca.key" -CAcreateserial \
    -out "$crt" -days 825 -sha256 -extfile "$ext"

  # Copy CA cert for convenience
  cp "$CA_DIR/ca.crt" "$dir/ca.crt"

  rm -f "$csr" "$ext"

  # Restrict file permissions
  chmod 600 "$key"
  chmod 644 "$crt" "$dir/ca.crt"
}

generate_broker_cert broker-1
generate_broker_cert broker-2
generate_broker_cert broker-3

echo "Certificates generated under $CERTS_DIR."

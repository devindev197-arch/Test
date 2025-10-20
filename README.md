## Kafka KRaft cluster (3 controllers, 3 brokers) with SASL_SSL (SCRAM) and TLS

This repo launches a Kafka 3.7 KRaft cluster using Bitnami images:
- 3 controllers (no external ports)
- 3 brokers (SASL_SSL on internal+external listeners)
- SCRAM-SHA-512 for auth, no JAAS files required (Bitnami envs create users)
- TLS via self-signed CA + per-broker certs

### Prerequisites
- Docker + Docker Compose
- OpenSSL

### Layout
- `docker-compose.yml`: cluster definition
- `scripts/generate-certs.sh`: creates a CA and `server.{key,crt}` for each broker
- `certs/`: generated TLS materials (ignored by git)
- `clients/kcat.properties`: SASL_SSL client config for kcat
- `.env`: users/passwords and KRaft cluster ID

### Quick start
1) Generate TLS certs

```bash
bash scripts/generate-certs.sh
```

2) Start the cluster

```bash
docker compose up -d
```

3) Verify with kcat

```bash
kcat -L -F clients/kcat.properties
```

Or produce/consume:

```bash
# Create topic
kcat -F clients/kcat.properties -X request.timeout.ms=15000 -t demo -P <<<'hello'

# Consume
kcat -F clients/kcat.properties -t demo -C -e -q -o beginning
```

### Users and credentials
Set in `.env`:
- `KAFKA_SUPER_USER=admin`
- `KAFKA_CLIENT_USERS=admin,client,interbroker`
- `KAFKA_CLIENT_PASSWORDS=admin-secret,client-secret,interbroker-secret`
- `KAFKA_INTER_BROKER_USER=interbroker`
- `KAFKA_INTER_BROKER_PASSWORD=interbroker-secret`

Bitnami will create these users and the inter-broker credentials at first boot.

### Ports
- `19092`, `19093`, `19094`: external SASL_SSL listeners for brokers 1..3

### Notes
- Certs are mounted per broker from `certs/broker-{1,2,3}` and must include `server.key`, `server.crt`, and `ca.crt`.
- The cert SAN includes `localhost` and the container hostname (e.g., `broker-1`).
- The authorizer is enabled; set ACLs as needed. Superuser is `admin` by default.

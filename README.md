# Performance Ledger System

The "TSMC of Performance" - a version-controlled ledger bridging Writing Metadata (Why) and Performance Metadata (How).

## Quick Start

See [QUICKSTART.md](QUICKSTART.md) for 5-minute setup.

```bash
npm install
cp .env.example .env
# Configure .env with AWS/MongoDB credentials
npm run deploy:agents
npm run test:system
npm start
```

## Documentation

- [QUICKSTART.md](QUICKSTART.md) - 5-minute setup guide
- [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) - Full production deployment
- [docs/NOVA_SETUP.md](docs/NOVA_SETUP.md) - Nova Agents SDK configuration
- [docs/BIOMETRIC_CAPTURE.md](docs/BIOMETRIC_CAPTURE.md) - Polar H10 + audio setup
- [docs/ENCRYPTION_SECURITY.md](docs/ENCRYPTION_SECURITY.md) - Security architecture

## The Stack

- TypeScript for type-safe emotional vectors
- MongoDB for version-controlled ledger (AES-256-GCM encrypted)
- Nova Agents SDK for orchestration
- Astro-JSON spec for robot translation
- Cloudflare Tunnel for secure data transmission
- Cloudflare Workers/KV/R2 for edge compute and backup

## Project Burnham

Translates human emotion into robot control parameters for Astro/Optimus integration.

## Infrastructure

- AWS Agent Plugins (front-end)
- OpenClaw Mac Studio clusters (compute)
- Hybrid architecture to avoid egress tax


## Security & Encryption

All biometric data (PHI) is encrypted using AES-256-GCM:
- Encrypted at rest in MongoDB
- Encrypted in transit via Cloudflare Tunnel (TLS 1.3)
- Actor IDs hashed with SHA-256 for de-identification
- Cloudflare KV for encrypted backups
- Cloudflare R2 for encrypted archives (zero egress fees)

See [docs/ENCRYPTION_SECURITY.md](docs/ENCRYPTION_SECURITY.md) for details.

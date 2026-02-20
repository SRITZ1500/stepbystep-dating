# Encryption & Security Architecture

## Overview

The Performance Ledger System implements military-grade encryption for all biometric data (PHI - Protected Health Information) with Cloudflare Tunnel integration for secure data transmission.

## Encryption Stack

### AES-256-GCM
- **Algorithm**: AES-256-GCM (Galois/Counter Mode)
- **Key Size**: 256 bits
- **IV Size**: 12 bytes (96 bits) - randomly generated per encryption
- **Authentication**: Built-in AEAD (Authenticated Encryption with Associated Data)
- **Auth Tag**: 16 bytes for integrity verification

### Key Management
- Master encryption key stored in environment variables
- Key rotation supported via `keyId` field
- Ephemeral session keys for temporary data
- Integration with Cloudflare Workers Secrets (production)

## Data Classification

### Tier 1: Encrypted at Rest & Transit (PHI)
- HRV metrics (R-R intervals, SDNN, RMSSD, LF/HF)
- Respiratory metrics (rate, depth, regularity)
- Biological cost measurements
- Actor identifiers (hashed with SHA-256)

### Tier 2: Encrypted in Transit Only
- Script intents (subtext encrypted)
- Performance quality scores
- Session metadata

### Tier 3: Plaintext (Non-sensitive)
- Timestamps
- Line numbers
- Take numbers
- Aggregate statistics

## Cloudflare Integration

### Cloudflare Tunnel
Secure, encrypted tunnel from OpenClaw clusters to cloud without exposing ports.

**Benefits:**
- No inbound firewall rules needed
- Zero-trust network access
- DDoS protection
- Automatic TLS/SSL

**Setup:**
```bash
# Install cloudflared
brew install cloudflare/cloudflare/cloudflared

# Authenticate
cloudflared tunnel login

# Create tunnel
cloudflared tunnel create performance-ledger

# Configure tunnel
cloudflared tunnel route dns performance-ledger performance-ledger.yourdomain.com

# Run tunnel
cloudflared tunnel run performance-ledger
```

### Cloudflare Workers
Serverless edge compute for encryption/decryption operations.

**Use Cases:**
- Pre-processing encrypted data before MongoDB
- Serving encrypted data to authorized clients
- Key rotation automation
- Audit log generation

### Cloudflare KV
Distributed key-value store for encrypted backups.

**Features:**
- Global edge replication
- TTL-based expiration
- Encrypted at rest
- Sub-50ms read latency

### Cloudflare R2
S3-compatible object storage for encrypted archives.

**Benefits:**
- Zero egress fees (vs AWS S3)
- Encrypted at rest
- Lifecycle policies
- Immutable backups

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                    OpenClaw Mac Studio Cluster               │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐  │
│  │  Polar H10   │───▶│  Encryption  │───▶│   MongoDB    │  │
│  │  Audio Mic   │    │  AES-256-GCM │    │  (Encrypted) │  │
│  └──────────────┘    └──────────────┘    └──────────────┘  │
│                              │                               │
└──────────────────────────────┼───────────────────────────────┘
                               │
                               ▼
                    ┌──────────────────────┐
                    │ Cloudflare Tunnel    │
                    │ (TLS 1.3 Encrypted)  │
                    └──────────────────────┘
                               │
                ┌──────────────┼──────────────┐
                │              │              │
                ▼              ▼              ▼
        ┌──────────┐   ┌──────────┐   ┌──────────┐
        │ Workers  │   │    KV    │   │    R2    │
        │ (Compute)│   │ (Backup) │   │ (Archive)│
        └──────────┘   └──────────┘   └──────────┘
```

## Usage

### Initialize Encrypted Ledger

```typescript
import { EncryptedLedger } from './ledger/encrypted-ledger.js';

const ledger = new EncryptedLedger(process.env.MONGODB_URI);

// Enable Cloudflare integration
ledger.enableCloudflare(
  {
    tunnelId: process.env.CLOUDFLARE_TUNNEL_ID,
    accountId: process.env.CLOUDFLARE_ACCOUNT_ID,
    apiToken: process.env.CLOUDFLARE_API_TOKEN,
    tunnelSecret: process.env.CLOUDFLARE_TUNNEL_SECRET,
    hostname: process.env.CLOUDFLARE_HOSTNAME,
  },
  {
    accountId: process.env.CLOUDFLARE_ACCOUNT_ID,
    apiToken: process.env.CLOUDFLARE_API_TOKEN,
    workerName: process.env.CLOUDFLARE_WORKER_NAME,
    kvNamespaceId: process.env.CLOUDFLARE_KV_NAMESPACE_ID,
    r2BucketName: process.env.CLOUDFLARE_R2_BUCKET_NAME,
  }
);

await ledger.connect();
```

### Commit Encrypted Data

```typescript
// Automatically encrypted before storage
await ledger.commitIntentCostDelta(delta);

// Sync to Cloudflare KV for backup
await ledger.syncToCloudflare(sessionId);
```

### Export Encrypted Archive

```typescript
// Export session as encrypted buffer
const encrypted = await ledger.exportEncrypted(sessionId);

// Upload to Cloudflare R2
await workerClient.uploadToR2(
  `sessions/${sessionId}.enc`,
  encrypted,
  { 'Content-Type': 'application/octet-stream' }
);
```

### Audit Trail

```typescript
// Generate compliance audit log
const auditLog = await ledger.generateAuditLog(sessionId);

// Shows: timestamp, hashed actor ID, encryption status, key ID
console.log(auditLog);
```

## Compliance

### AB 2013 (California AI Training Data)
- ✓ Encrypted storage of biometric data
- ✓ Hashed actor identifiers (de-identification)
- ✓ Audit trail with timestamps
- ✓ Consent management integration points

### HIPAA (Health Insurance Portability and Accountability Act)
- ✓ PHI encrypted at rest (AES-256)
- ✓ PHI encrypted in transit (TLS 1.3)
- ✓ Access controls via Cloudflare Zero Trust
- ✓ Audit logs for all data access

### GDPR (General Data Protection Regulation)
- ✓ Right to erasure (delete by actor ID hash)
- ✓ Data portability (encrypted export)
- ✓ Pseudonymization (hashed identifiers)
- ✓ Encryption by default

## Security Best Practices

### Key Rotation
```typescript
// Generate new master key
const newKey = crypto.randomBytes(32).toString('hex');

// Update environment variable
process.env.ENCRYPTION_MASTER_KEY = newKey;

// Re-encrypt existing data with new key
// (implement migration script)
```

### Access Control
- Use Cloudflare Zero Trust for authentication
- Implement role-based access control (RBAC)
- Audit all data access attempts
- Rate limit API endpoints

### Monitoring
- Track encryption/decryption failures
- Monitor key usage patterns
- Alert on suspicious access patterns
- Log all Cloudflare Tunnel connections

## Cost Optimization

### Cloudflare vs AWS
- **Cloudflare R2**: $0.015/GB/month storage, $0 egress
- **AWS S3**: $0.023/GB/month storage, $0.09/GB egress
- **Savings**: ~90% on egress costs for large datasets

### OpenClaw Strategy
- Heavy compute on local Mac Studio clusters (liquid-cooled)
- Only sync encrypted results to cloud
- Minimize data transfer costs
- Own the infrastructure stack

## References

- [Cloudflare Tunnel Documentation](https://developers.cloudflare.com/cloudflare-one/connections/connect-apps/)
- [Cloudflare Workers KV](https://developers.cloudflare.com/workers/runtime-apis/kv/)
- [Cloudflare R2](https://developers.cloudflare.com/r2/)
- [AES-GCM Specification](https://csrc.nist.gov/publications/detail/sp/800-38d/final)

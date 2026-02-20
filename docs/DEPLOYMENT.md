# Deployment Guide - Going Live with Nova Agents SDK

## Prerequisites

1. **AWS Account** with Bedrock access
2. **MongoDB** instance (Atlas or self-hosted)
3. **Cloudflare Account** (optional but recommended)
4. **Node.js** 20+ installed
5. **Polar H10** ECG strap (for biometric capture)

## Step 1: AWS Bedrock Setup

### Enable Amazon Nova Models

1. Go to AWS Console → Amazon Bedrock
2. Navigate to "Model access" in the left sidebar
3. Click "Manage model access"
4. Enable these models:
   - `us.amazon.nova-premier-v1:0` (recommended)
   - `us.amazon.nova-pro-v1:0` (alternative)
   - `us.amazon.nova-lite-v1:0` (cost-effective)
5. Wait for access approval (usually instant)

### Create IAM Role for Nova Agent

```bash
# Create IAM policy
aws iam create-policy \
  --policy-name NovaAgentPolicy \
  --policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {
        "Effect": "Allow",
        "Action": [
          "bedrock:InvokeModel",
          "bedrock:CreateAgent",
          "bedrock:CreateAgentActionGroup",
          "bedrock:CreateAgentAlias",
          "bedrock:GetAgent",
          "bedrock:UpdateAgent"
        ],
        "Resource": "*"
      }
    ]
  }'

# Create IAM role
aws iam create-role \
  --role-name NovaAgentRole \
  --assume-role-policy-document '{
    "Version": "2012-10-17",
    "Statement": [
      {
        "Effect": "Allow",
        "Principal": {
          "Service": "bedrock.amazonaws.com"
        },
        "Action": "sts:AssumeRole"
      }
    ]
  }'

# Attach policy to role
aws iam attach-role-policy \
  --role-name NovaAgentRole \
  --policy-arn arn:aws:iam::YOUR_ACCOUNT_ID:policy/NovaAgentPolicy
```

### Get Role ARN

```bash
aws iam get-role --role-name NovaAgentRole --query 'Role.Arn' --output text
```

## Step 2: MongoDB Setup

### Option A: MongoDB Atlas (Recommended)

1. Go to [mongodb.com/cloud/atlas](https://www.mongodb.com/cloud/atlas)
2. Create free cluster (M0) or paid tier
3. Create database user with read/write permissions
4. Whitelist your IP address (or 0.0.0.0/0 for development)
5. Get connection string: `mongodb+srv://username:password@cluster.mongodb.net/`

### Option B: Local MongoDB

```bash
# macOS
brew install mongodb-community
brew services start mongodb-community

# Connection string
mongodb://localhost:27017
```

## Step 3: Environment Configuration

```bash
# Copy example environment file
cp .env.example .env

# Edit .env with your credentials
nano .env
```

### Required Environment Variables

```bash
# AWS Configuration
AWS_REGION=us-east-1
AWS_ACCESS_KEY_ID=AKIAIOSFODNN7EXAMPLE
AWS_SECRET_ACCESS_KEY=wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY

# Nova Agent Configuration
NOVA_MODEL_ID=us.amazon.nova-premier-v1:0
NOVA_AGENT_ROLE_ARN=arn:aws:iam::123456789012:role/NovaAgentRole

# MongoDB Configuration
MONGODB_URI=mongodb+srv://username:password@cluster.mongodb.net/
MONGODB_DB_NAME=performance_ledger

# Encryption Configuration (generate with: node -e "console.log(require('crypto').randomBytes(32).toString('hex'))")
ENCRYPTION_MASTER_KEY=your_256_bit_hex_key_here
```

## Step 4: Install Dependencies

```bash
npm install
```

## Step 5: Deploy Nova Agents

### Create Agents in AWS Bedrock

```typescript
// Run this script to create agents
import { NovaAgentOrchestrator } from './src/agents/nova-agent-config.js';

const orchestrator = new NovaAgentOrchestrator({
  agentName: 'performance-ledger-agent',
  modelId: process.env.NOVA_MODEL_ID,
  region: process.env.AWS_REGION,
  roleArn: process.env.NOVA_AGENT_ROLE_ARN,
});

// Create the agent
const agentId = await orchestrator.createAgent(`
  You are a performance analysis agent for the Performance Ledger System.
  Your role is to analyze emotional primitives, compute limbic deltas, and 
  translate biological responses into robot-executable commands.
  
  You have access to:
  - 48-emotion taxonomy (Plutchik's wheel + performance states)
  - HRV metrics (SDNN, RMSSD, LF/HF ratio)
  - Respiratory metrics (rate, depth, regularity)
  - Script intent data (emotion, intensity, valence, arousal)
  
  Your outputs must be mathematically precise and AB 2013 compliant.
`);

console.log('Agent created:', agentId);
```

Save this as `scripts/deploy-agents.ts` and run:

```bash
npx tsx scripts/deploy-agents.ts
```

## Step 6: Cloudflare Setup (Optional but Recommended)

### Install Cloudflared

```bash
brew install cloudflare/cloudflare/cloudflared
```

### Create Tunnel

```bash
# Authenticate
cloudflared tunnel login

# Create tunnel
cloudflared tunnel create performance-ledger

# Note the Tunnel ID from output
```

### Configure Tunnel

Create `~/.cloudflared/config.yml`:

```yaml
tunnel: YOUR_TUNNEL_ID
credentials-file: /Users/YOUR_USERNAME/.cloudflared/YOUR_TUNNEL_ID.json

ingress:
  - hostname: performance-ledger.yourdomain.com
    service: http://localhost:3000
  - service: http_status:404
```

### Route DNS

```bash
cloudflared tunnel route dns performance-ledger performance-ledger.yourdomain.com
```

### Deploy Cloudflare Worker

```bash
# Install Wrangler CLI
npm install -g wrangler

# Login to Cloudflare
wrangler login

# Create KV namespace
wrangler kv:namespace create "PERFORMANCE_LEDGER_KV"

# Create R2 bucket
wrangler r2 bucket create performance-ledger-backup

# Update wrangler.toml with IDs

# Deploy worker
wrangler deploy
```

### Set Secrets

```bash
wrangler secret put TUNNEL_SECRET
# Enter your tunnel secret when prompted

wrangler secret put ENCRYPTION_KEY
# Enter your encryption key when prompted
```

## Step 7: Start the System

### Development Mode

```bash
npm run dev
```

### Production Mode

```bash
# Build
npm run build

# Start
npm start
```

### With Cloudflare Tunnel

```bash
# Terminal 1: Start application
npm start

# Terminal 2: Start tunnel
cloudflared tunnel run performance-ledger
```

## Step 8: Test the System

### Test Script

```typescript
import { BiometricOrchestrator } from './src/biometric-orchestrator.js';

async function test() {
  const orchestrator = new BiometricOrchestrator('test-session-001', 'actor-test');
  
  // Enable Cloudflare (if configured)
  if (process.env.CLOUDFLARE_TUNNEL_ID) {
    orchestrator.enableCloudflare(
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
  }
  
  await orchestrator.initialize();
  await orchestrator.startCapture();
  
  // Process a test take
  const scriptIntent = {
    lineNumber: 1,
    text: 'Test line',
    intendedEmotion: 'joy',
    intendedIntensity: 0.7,
    intendedValence: 0.8,
    intendedArousal: 0.6,
  };
  
  const delta = await orchestrator.processTake(scriptIntent, 1);
  
  console.log('✓ Test successful!');
  console.log('Emotional Alignment:', delta.delta.emotionalAlignment);
  console.log('Authenticity:', delta.delta.authenticity);
  
  await orchestrator.shutdown();
}

test().catch(console.error);
```

Save as `scripts/test-system.ts` and run:

```bash
npx tsx scripts/test-system.ts
```

## Step 9: Connect Polar H10

### Bluetooth Pairing

1. Turn on Polar H10 strap
2. Wear it correctly (electrodes on skin)
3. Pair via Bluetooth settings on your Mac
4. Note the device ID

### Test Connection

```typescript
import { PolarH10Adapter } from './src/sensors/polar-h10-adapter.js';

const polar = new PolarH10Adapter();
await polar.connect('YOUR_DEVICE_ID');
await polar.startECGStream((data) => {
  console.log('Heart Rate:', data.heartRate);
  console.log('R-R Intervals:', data.rrIntervals);
});
```

## Step 10: Production Checklist

- [ ] AWS Bedrock access enabled
- [ ] Nova Agent created and tested
- [ ] MongoDB connection verified
- [ ] Encryption key generated and secured
- [ ] Cloudflare Tunnel configured (optional)
- [ ] Cloudflare Worker deployed (optional)
- [ ] Polar H10 connected and streaming
- [ ] Audio input configured
- [ ] Environment variables set
- [ ] SSL/TLS certificates configured
- [ ] Backup strategy implemented
- [ ] Monitoring and logging enabled
- [ ] AB 2013 compliance verified
- [ ] HIPAA compliance verified (if applicable)

## Monitoring

### Check Agent Status

```bash
aws bedrock-agent get-agent --agent-id YOUR_AGENT_ID
```

### Check MongoDB Connection

```bash
mongosh "YOUR_MONGODB_URI" --eval "db.adminCommand('ping')"
```

### Check Cloudflare Tunnel

```bash
cloudflared tunnel info performance-ledger
```

### View Logs

```bash
# Application logs
tail -f logs/performance-ledger.log

# Cloudflare Worker logs
wrangler tail
```

## Troubleshooting

### Nova Agent Not Responding

1. Check IAM role permissions
2. Verify model access in Bedrock console
3. Check AWS credentials in `.env`
4. Review CloudWatch logs

### MongoDB Connection Failed

1. Check connection string format
2. Verify IP whitelist in Atlas
3. Test with `mongosh` CLI
4. Check firewall rules

### Polar H10 Not Connecting

1. Ensure Bluetooth is enabled
2. Check battery level
3. Re-pair device
4. Verify device ID

### Encryption Errors

1. Verify `ENCRYPTION_MASTER_KEY` is 64 hex characters (256 bits)
2. Check key rotation hasn't broken old data
3. Verify MongoDB has encrypted data

## Cost Estimates

### AWS Bedrock (Nova Premier)
- Input: $3.00 per 1M tokens
- Output: $15.00 per 1M tokens
- Estimated: $50-200/month for moderate usage

### MongoDB Atlas
- M0 (Free): 512MB storage
- M10 (Shared): $0.08/hour (~$57/month)
- M30 (Dedicated): $0.54/hour (~$389/month)

### Cloudflare
- Workers: $5/month (10M requests)
- KV: $0.50/GB/month
- R2: $0.015/GB/month (zero egress)
- Tunnel: Free

### Total Estimated Cost
- Development: $0-10/month (free tiers)
- Production: $100-500/month (depending on scale)

## Next Steps

1. Set up monitoring and alerting
2. Implement automated backups
3. Configure CI/CD pipeline
4. Set up staging environment
5. Document API endpoints
6. Create user documentation
7. Implement rate limiting
8. Set up error tracking (Sentry, etc.)
9. Configure log aggregation
10. Plan for scaling

## Support

- AWS Bedrock: [AWS Support](https://console.aws.amazon.com/support/)
- MongoDB: [MongoDB Support](https://www.mongodb.com/support)
- Cloudflare: [Cloudflare Support](https://support.cloudflare.com/)
- Nova Agents SDK: [AWS Documentation](https://docs.aws.amazon.com/nova/)

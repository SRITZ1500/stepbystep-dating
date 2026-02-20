# Quick Start - 5 Minutes to Live

## 1. Install Dependencies

```bash
npm install
```

## 2. Configure Environment

```bash
cp .env.example .env
```

Edit `.env` with your credentials:

```bash
# AWS (get from AWS Console)
AWS_REGION=us-east-1
AWS_ACCESS_KEY_ID=your_key
AWS_SECRET_ACCESS_KEY=your_secret

# Nova Agent (get from AWS Bedrock)
NOVA_MODEL_ID=us.amazon.nova-premier-v1:0
NOVA_AGENT_ROLE_ARN=arn:aws:iam::YOUR_ACCOUNT:role/NovaAgentRole

# MongoDB (get from MongoDB Atlas)
MONGODB_URI=mongodb+srv://user:pass@cluster.mongodb.net/
MONGODB_DB_NAME=performance_ledger

# Encryption (generate with: node -e "console.log(require('crypto').randomBytes(32).toString('hex'))")
ENCRYPTION_MASTER_KEY=your_256_bit_hex_key
```

## 3. Enable AWS Bedrock Access

1. Go to [AWS Bedrock Console](https://console.aws.amazon.com/bedrock/)
2. Click "Model access" → "Manage model access"
3. Enable `us.amazon.nova-premier-v1:0`
4. Wait for approval (usually instant)

## 4. Deploy Nova Agents

```bash
npm run deploy:agents
```

This creates your Nova Agent in AWS Bedrock. Copy the Agent ID to your `.env`:

```bash
NOVA_AGENT_ID=your_agent_id
```

## 5. Test the System

```bash
npm run test:system
```

You should see:
```
✅ All tests passed!
System is ready for production use.
```

## 6. Start Capturing

```bash
npm start
```

## Optional: Cloudflare Setup

For production encryption and zero-egress costs:

```bash
# Install cloudflared
brew install cloudflare/cloudflare/cloudflared

# Create tunnel
cloudflared tunnel login
cloudflared tunnel create performance-ledger

# Deploy worker
npm install -g wrangler
wrangler login
wrangler deploy
```

Add Cloudflare config to `.env`:

```bash
CLOUDFLARE_TUNNEL_ID=your_tunnel_id
CLOUDFLARE_ACCOUNT_ID=your_account_id
CLOUDFLARE_API_TOKEN=your_api_token
CLOUDFLARE_TUNNEL_SECRET=your_tunnel_secret
CLOUDFLARE_HOSTNAME=performance-ledger.yourdomain.com
CLOUDFLARE_WORKER_NAME=performance-ledger-worker
CLOUDFLARE_KV_NAMESPACE_ID=your_kv_namespace_id
CLOUDFLARE_R2_BUCKET_NAME=performance-ledger-backup
```

## Troubleshooting

### "Model access denied"
- Go to AWS Bedrock Console → Model access
- Enable Nova models
- Wait 1-2 minutes for propagation

### "MongoDB connection failed"
- Check connection string format
- Verify IP whitelist in MongoDB Atlas
- Test with: `mongosh "YOUR_URI" --eval "db.adminCommand('ping')"`

### "IAM role not found"
- Create IAM role with Bedrock permissions
- See [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) for full IAM setup

## Next Steps

- Read [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) for production setup
- Read [docs/BIOMETRIC_CAPTURE.md](docs/BIOMETRIC_CAPTURE.md) for Polar H10 setup
- Read [docs/ENCRYPTION_SECURITY.md](docs/ENCRYPTION_SECURITY.md) for security details

## Support

- AWS Bedrock: https://docs.aws.amazon.com/bedrock/
- MongoDB: https://www.mongodb.com/docs/
- Cloudflare: https://developers.cloudflare.com/

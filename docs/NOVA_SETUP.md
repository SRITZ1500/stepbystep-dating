# Nova Agents SDK Setup

## Architecture

The Performance Ledger System uses Amazon Nova through a multi-agent orchestration pattern:

1. **Capture Agent**: Normalizes raw sensor data into emotional primitives
2. **Analysis Agent**: Computes limbic deltas (physiological changes)
3. **Translation Agent**: Converts emotional vectors to Astro-JSON for robots
4. **Validation Agent**: Ensures data quality and AB 2013 compliance

## AWS Setup

### 1. Enable Amazon Bedrock Access

```bash
# Request model access in AWS Console
# Navigate to: Amazon Bedrock > Model access
# Enable: us.amazon.nova-premier-v1:0
```

### 2. Create IAM Role for Nova Agent

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "bedrock:InvokeModel",
        "bedrock:CreateAgent",
        "bedrock:CreateAgentActionGroup"
      ],
      "Resource": "*"
    }
  ]
}
```

### 3. Configure Environment

Copy `.env.example` to `.env` and fill in your AWS credentials:

```bash
cp .env.example .env
```

## Agent Orchestration Flow

```
Raw Sensor Data
    ↓
[Capture Agent] → Emotional Primitive
    ↓
[Analysis Agent] → Limbic Delta
    ↓
[Validation Agent] → Quality Check
    ↓
[Translation Agent] → Astro-JSON
    ↓
[Validation Agent] → AB 2013 Compliance
    ↓
MongoDB Ledger (Version-Controlled)
```

## Nova Model Configuration

Using `us.amazon.nova-premier-v1:0` for:
- Advanced reasoning for emotion classification
- Tool use for API integration
- Context retention across agent interactions

## References

- [AWS Nova Agents Documentation](https://docs.aws.amazon.com/nova/latest/userguide/agents.html)
- [Bedrock Runtime API](https://docs.aws.amazon.com/bedrock/latest/APIReference/welcome.html)

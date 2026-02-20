#!/usr/bin/env tsx
import { NovaAgentOrchestrator } from '../src/agents/nova-agent-config.js';
import * as dotenv from 'dotenv';

dotenv.config();

async function deployAgents() {
  console.log('🚀 Deploying Nova Agents to AWS Bedrock...\n');

  // Validate environment variables
  const required = ['AWS_REGION', 'NOVA_MODEL_ID', 'NOVA_AGENT_ROLE_ARN'];
  for (const key of required) {
    if (!process.env[key]) {
      throw new Error(`Missing required environment variable: ${key}`);
    }
  }

  const orchestrator = new NovaAgentOrchestrator({
    agentName: 'performance-ledger-agent',
    modelId: process.env.NOVA_MODEL_ID!,
    region: process.env.AWS_REGION!,
    roleArn: process.env.NOVA_AGENT_ROLE_ARN!,
  });

  try {
    // Create main performance analysis agent
    console.log('Creating Performance Analysis Agent...');
    const agentId = await orchestrator.createAgent(`
You are a performance analysis agent for the Performance Ledger System.

Your role is to analyze emotional primitives, compute limbic deltas, and translate biological responses into robot-executable commands (Astro-JSON).

CAPABILITIES:
- Analyze 48-emotion taxonomy (Plutchik's wheel + performance states)
- Process HRV metrics (SDNN, RMSSD, pNN50, LF/HF ratio, stress index)
- Evaluate respiratory metrics (rate, depth, regularity)
- Assess script intent vs biological cost alignment
- Generate authenticity scores for performances
- Detect fatigue patterns and recommend breaks

EMOTIONAL TAXONOMY:
- Primary: joy, trust, fear, surprise, sadness, disgust, anger, anticipation
- Gradients: serenity→joy→ecstasy, apprehension→fear→terror, etc.
- Complex: love, guilt, shame, pride, envy, hope, anxiety, nostalgia
- Performance: tension, release, hesitation, conviction, yearning, resignation

VALENCE-AROUSAL-INTENSITY MODEL:
- Valence: -1 (negative) to +1 (positive)
- Arousal: 0 (calm) to 1 (excited)
- Intensity: 0 (subtle) to 1 (extreme)

COMPLIANCE:
- All outputs must be AB 2013 compliant
- Biometric data is PHI - handle with care
- Actor IDs are hashed for de-identification
- Maintain audit trail for all analyses

OUTPUT FORMAT:
- Emotional alignment: -1 to 1
- Cost efficiency: 0 to 1
- Authenticity: 0 to 1
- Performance quality scores
- Actionable insights for directors/actors
    `);

    console.log('✓ Agent created successfully!');
    console.log('Agent ID:', agentId);
    console.log('\nAdd this to your .env file:');
    console.log(`NOVA_AGENT_ID=${agentId}`);

    // Create action groups for specific tasks
    console.log('\nCreating Action Groups...');

    const emotionAnalysisSchema = {
      openapi: '3.0.0',
      info: {
        title: 'Emotion Analysis API',
        version: '1.0.0',
      },
      paths: {
        '/analyze-emotion': {
          post: {
            summary: 'Analyze emotional primitive from sensor data',
            operationId: 'analyzeEmotion',
            requestBody: {
              required: true,
              content: {
                'application/json': {
                  schema: {
                    type: 'object',
                    properties: {
                      pupilDiameter: { type: 'number' },
                      breathRate: { type: 'number' },
                      gazeAngle: { type: 'number' },
                      valence: { type: 'number' },
                      arousal: { type: 'number' },
                    },
                  },
                },
              },
            },
            responses: {
              '200': {
                description: 'Emotional primitive classification',
                content: {
                  'application/json': {
                    schema: {
                      type: 'object',
                      properties: {
                        emotion: { type: 'string' },
                        intensity: { type: 'number' },
                        confidence: { type: 'number' },
                      },
                    },
                  },
                },
              },
            },
          },
        },
      },
    };

    await orchestrator.createActionGroup(
      agentId,
      'emotion-analysis',
      emotionAnalysisSchema
    );

    console.log('✓ Action group "emotion-analysis" created');

    console.log('\n✅ Deployment complete!');
    console.log('\nNext steps:');
    console.log('1. Add NOVA_AGENT_ID to your .env file');
    console.log('2. Test the agent with: npm run test');
    console.log('3. Start capturing: npm start');

  } catch (error) {
    console.error('❌ Deployment failed:', error);
    process.exit(1);
  }
}

deployAgents();

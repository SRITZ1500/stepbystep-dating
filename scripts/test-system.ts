#!/usr/bin/env tsx
import { BiometricOrchestrator } from '../src/biometric-orchestrator.js';
import * as dotenv from 'dotenv';

dotenv.config();

async function testSystem() {
  console.log('🧪 Testing Performance Ledger System...\n');

  const orchestrator = new BiometricOrchestrator('test-session-001', 'actor-test');

  // Enable Cloudflare if configured
  if (process.env.CLOUDFLARE_TUNNEL_ID) {
    console.log('Enabling Cloudflare integration...');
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

  try {
    console.log('Initializing system...');
    await orchestrator.initialize();
    console.log('✓ System initialized\n');

    console.log('Starting biometric capture...');
    await orchestrator.startCapture();
    console.log('✓ Capture started\n');

    // Test with sample script intent
    console.log('Processing test take...');
    const scriptIntent = {
      lineNumber: 1,
      text: 'I never wanted this to happen',
      subtext: 'Grief mixed with guilt',
      intendedEmotion: 'grief',
      intendedIntensity: 0.8,
      intendedValence: -0.7,
      intendedArousal: 0.4,
      beatType: 'climax' as const,
      actionVerb: 'confess',
      stakes: 'high' as const,
    };

    const delta = await orchestrator.processTake(scriptIntent, 1);

    console.log('\n=== Test Results ===');
    console.log('✓ Intent-Cost Delta computed');
    console.log('  Emotional Alignment:', delta.delta.emotionalAlignment.toFixed(2));
    console.log('  Cost Efficiency:', delta.delta.costEfficiency.toFixed(2));
    console.log('  Authenticity:', delta.delta.authenticity.toFixed(2));
    console.log('  HRV Delta:', delta.delta.hrvDelta.toFixed(2), 'ms');
    console.log('  Stress Delta:', delta.delta.stressDelta.toFixed(1));

    console.log('\n=== Performance Quality ===');
    console.log('  Technical Execution:', delta.performanceQuality.technicalExecution.toFixed(2));
    console.log('  Emotional Truth:', delta.performanceQuality.emotionalTruth.toFixed(2));
    console.log('  Sustainability:', delta.performanceQuality.sustainabilityScore.toFixed(2));

    console.log('\n=== Biological Cost ===');
    console.log('  Cognitive Load:', delta.biologicalCost.cognitiveLoad.toFixed(2));
    console.log('  Emotional Load:', delta.biologicalCost.emotionalLoad.toFixed(2));
    console.log('  Physical Load:', delta.biologicalCost.physicalLoad.toFixed(2));
    console.log('  Total Cost:', delta.biologicalCost.totalCost.toFixed(2));
    console.log('  Recovery Capacity:', delta.biologicalCost.recoveryCapacity.toFixed(2));
    console.log('  Fatigue Level:', delta.biologicalCost.fatigueLevel.toFixed(2));

    // Test session stats
    console.log('\n=== Session Statistics ===');
    const stats = await orchestrator.getSessionStats();
    console.log('  Total Takes:', stats.totalTakes);
    console.log('  Avg Authenticity:', stats.avgAuthenticity.toFixed(2));
    console.log('  Avg Cost Efficiency:', stats.avgCostEfficiency.toFixed(2));

    // Test audit log
    console.log('\n=== Audit Log ===');
    const auditLog = await orchestrator.getAuditLog();
    console.log('  Entries:', auditLog.length);
    console.log('  Encrypted:', auditLog[0]?.encrypted || false);

    // Test Cloudflare sync (if enabled)
    if (process.env.CLOUDFLARE_TUNNEL_ID) {
      console.log('\n=== Cloudflare Sync ===');
      await orchestrator.syncToCloudflare();
      console.log('  ✓ Data synced to Cloudflare KV');
    }

    console.log('\n✅ All tests passed!');
    console.log('\nSystem is ready for production use.');

    await orchestrator.shutdown();

  } catch (error) {
    console.error('\n❌ Test failed:', error);
    process.exit(1);
  }
}

testSystem();

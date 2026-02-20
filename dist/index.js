import { PerformanceOrchestrator } from './orchestrator.js';
import { BiometricOrchestrator } from './biometric-orchestrator.js';
export { PerformanceOrchestrator, BiometricOrchestrator };
export * from './types/emotional-primitives.js';
export * from './types/biometric-data.js';
export * from './agents/nova-agent-config.js';
// Example usage
async function main() {
    // Example 1: Biometric capture with Intent-Cost Delta
    const biometricOrch = new BiometricOrchestrator('session-001', 'actor-john-doe');
    await biometricOrch.initialize();
    console.log('\n=== Performance Ledger System ===');
    console.log('Nova Agents SDK: ONLINE');
    console.log('MongoDB Ledger: CONNECTED');
    console.log('Polar H10 ECG: CONNECTED');
    console.log('Audio Analyzer: READY');
    console.log('\nReady to capture Intent-Cost Delta\n');
    // Start capturing biometric data
    await biometricOrch.startCapture();
    // Process a take
    const scriptIntent = {
        lineNumber: 42,
        text: 'I never wanted this to happen',
        subtext: 'Grief mixed with guilt',
        intendedEmotion: 'grief',
        intendedIntensity: 0.8,
        intendedValence: -0.7,
        intendedArousal: 0.4,
        beatType: 'climax',
        actionVerb: 'confess',
        stakes: 'high',
    };
    const delta = await biometricOrch.processTake(scriptIntent, 1);
    console.log('\n=== Intent-Cost Delta ===');
    console.log('Emotional Alignment:', delta.delta.emotionalAlignment.toFixed(2));
    console.log('Cost Efficiency:', delta.delta.costEfficiency.toFixed(2));
    console.log('Authenticity:', delta.delta.authenticity.toFixed(2));
    console.log('HRV Delta:', delta.delta.hrvDelta.toFixed(2), 'ms');
    console.log('Respiratory Delta:', delta.delta.respiratoryDelta.toFixed(1), 'bpm');
    console.log('Stress Delta:', delta.delta.stressDelta.toFixed(1));
    console.log('\n=== Performance Quality ===');
    console.log('Technical Execution:', delta.performanceQuality.technicalExecution.toFixed(2));
    console.log('Emotional Truth:', delta.performanceQuality.emotionalTruth.toFixed(2));
    console.log('Sustainability:', delta.performanceQuality.sustainabilityScore.toFixed(2));
    console.log('\n=== Biological Cost ===');
    console.log('Cognitive Load:', delta.biologicalCost.cognitiveLoad.toFixed(2));
    console.log('Emotional Load:', delta.biologicalCost.emotionalLoad.toFixed(2));
    console.log('Physical Load:', delta.biologicalCost.physicalLoad.toFixed(2));
    console.log('Total Cost:', delta.biologicalCost.totalCost.toFixed(2));
    console.log('Recovery Capacity:', delta.biologicalCost.recoveryCapacity.toFixed(2));
    console.log('Fatigue Level:', delta.biologicalCost.fatigueLevel.toFixed(2));
    // Get session stats
    const stats = await biometricOrch.getSessionStats();
    console.log('\n=== Session Statistics ===');
    console.log('Total Takes:', stats.totalTakes);
    console.log('Avg Authenticity:', stats.avgAuthenticity.toFixed(2));
    console.log('Avg Cost Efficiency:', stats.avgCostEfficiency.toFixed(2));
    console.log('Avg Emotional Alignment:', stats.avgEmotionalAlignment.toFixed(2));
    await biometricOrch.shutdown();
}
if (import.meta.url === `file://${process.argv[1]}`) {
    main().catch(console.error);
}

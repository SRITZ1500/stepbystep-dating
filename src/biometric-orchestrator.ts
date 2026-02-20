import { EncryptedLedger } from './ledger/encrypted-ledger.js';
import { PolarH10Adapter } from './sensors/polar-h10-adapter.js';
import { AudioAnalyzer } from './sensors/audio-analyzer.js';
import { BiologicalCostAgent } from './agents/biological-cost-agent.js';
import { NovaAgentOrchestrator } from './agents/nova-agent-config.js';
import type { ScriptIntent, IntentCostDelta } from './types/biometric-data.js';

export class BiometricOrchestrator {
  private polarH10: PolarH10Adapter;
  private audioAnalyzer: AudioAnalyzer;
  private biologicalCostAgent: BiologicalCostAgent;
  private ledger: EncryptedLedger;
  private sessionId: string;
  private actorId: string;
  private isCapturing: boolean = false;

  constructor(sessionId: string, actorId: string) {
    this.sessionId = sessionId;
    this.actorId = actorId;
    
    this.polarH10 = new PolarH10Adapter();
    this.audioAnalyzer = new AudioAnalyzer();
    
    const novaOrchestrator = new NovaAgentOrchestrator({
      agentName: 'biological-cost-agent',
      modelId: process.env.NOVA_MODEL_ID || 'us.amazon.nova-premier-v1:0',
      region: process.env.AWS_REGION || 'us-east-1',
      roleArn: process.env.NOVA_AGENT_ROLE_ARN || '',
    });
    
    this.biologicalCostAgent = new BiologicalCostAgent(novaOrchestrator);
    this.ledger = new EncryptedLedger(process.env.MONGODB_URI);
  }

  async initialize(): Promise<void> {
    console.log('Initializing Biometric Orchestrator...');
    
    // Connect to MongoDB
    await this.ledger.connect(process.env.MONGODB_DB_NAME);
    
    // Connect to Polar H10
    await this.polarH10.connect();
    
    // Capture baseline (30 seconds of rest)
    console.log('Capturing baseline (30 seconds)...');
    await this.captureBaseline();
    
    console.log('✓ Biometric Orchestrator ready');
  }

  private async captureBaseline(): Promise<void> {
    // Capture 30 seconds of baseline data
    const baselineData: any[] = [];
    
    const capturePromise = new Promise<void>((resolve) => {
      this.polarH10.startRRIntervalStream((data) => {
        baselineData.push(data);
      });
      
      setTimeout(() => resolve(), 30000);
    });
    
    await capturePromise;
    
    // Compute baseline HRV
    const baselineHRV = this.polarH10.computeHRV();
    
    // Capture baseline audio
    const baselineAudio = await this.audioAnalyzer.captureAudio(5000);
    const baselineRespiratory = this.audioAnalyzer.extractRespiratoryMetrics(
      baselineAudio,
      baselineHRV
    );
    
    // Set baseline for biological cost calculations
    this.biologicalCostAgent.setBaseline(baselineHRV, baselineRespiratory);
    
    console.log('Baseline captured:', {
      hrv: baselineHRV.sdnn.toFixed(2),
      respiratoryRate: baselineRespiratory.rate.toFixed(1),
      stressIndex: baselineHRV.stressIndex.toFixed(1),
    });
  }

  async startCapture(): Promise<void> {
    if (this.isCapturing) {
      throw new Error('Already capturing');
    }
    
    this.isCapturing = true;
    console.log('Starting biometric capture...');
    
    // Start ECG stream
    this.polarH10.startECGStream(async (data) => {
      await this.ledger.commitPolarH10Data(data);
    });
  }

  async stopCapture(): Promise<void> {
    this.isCapturing = false;
    console.log('Stopping biometric capture...');
  }

  async processTake(scriptIntent: ScriptIntent, takeNumber: number): Promise<IntentCostDelta> {
    if (!this.isCapturing) {
      throw new Error('Not capturing. Call startCapture() first.');
    }

    console.log(`Processing take ${takeNumber} for line ${scriptIntent.lineNumber}...`);
    
    // Capture audio during the take (estimate 10 seconds)
    const audioData = await this.audioAnalyzer.captureAudio(10000);
    await this.ledger.commitAudioData(audioData);
    
    // Compute current HRV
    const currentHRV = this.polarH10.computeHRV();
    
    // Extract respiratory metrics from audio + HRV
    const respiratoryMetrics = this.audioAnalyzer.extractRespiratoryMetrics(
      audioData,
      currentHRV
    );
    
    // Compute biological cost
    const biologicalCost = this.biologicalCostAgent.computeBiologicalCost(
      currentHRV,
      respiratoryMetrics
    );
    
    await this.ledger.commitBiologicalCost(biologicalCost);
    
    // Compute intent-cost delta
    const delta = await this.biologicalCostAgent.computeIntentCostDelta(
      scriptIntent,
      biologicalCost,
      this.sessionId,
      this.actorId,
      takeNumber
    );
    
    // Commit to ledger
    await this.ledger.commitIntentCostDelta(delta);
    
    // Generate insights
    const insights = this.biologicalCostAgent.generateInsights(delta);
    console.log('\nPerformance Insights:');
    insights.forEach(insight => console.log(insight));
    
    // Check for fatigue
    const fatigueCheck = await this.ledger.detectFatiguePattern(this.actorId, this.sessionId);
    if (fatigueCheck.isFatigued) {
      console.log(`\n⚠️ FATIGUE ALERT: ${fatigueCheck.recommendation}`);
    }
    
    return delta;
  }

  async getSessionStats() {
    return await this.ledger.getSessionStats(this.sessionId);
  }

  enableCloudflare(tunnelConfig?: any, workerConfig?: any): void {
    this.ledger.enableCloudflare(tunnelConfig, workerConfig);
  }

  async syncToCloudflare(): Promise<void> {
    await this.ledger.syncToCloudflare(this.sessionId);
  }

  async exportEncryptedSession(): Promise<Buffer> {
    return await this.ledger.exportEncrypted(this.sessionId);
  }

  async getAuditLog(): Promise<any[]> {
    return await this.ledger.generateAuditLog(this.sessionId);
  }

  async shutdown(): Promise<void> {
    await this.stopCapture();
    await this.polarH10.disconnect();
    await this.ledger.disconnect();
    console.log('Biometric Orchestrator shutdown complete');
  }
}

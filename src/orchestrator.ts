import { NovaAgentOrchestrator } from './agents/nova-agent-config.js';
import { CaptureAgent } from './agents/capture-agent.js';
import { MultimodalCaptureAgent } from './agents/multimodal-capture-agent.js';
import { AnalysisAgent } from './agents/analysis-agent.js';
import { TranslationAgent } from './agents/translation-agent.js';
import { ValidationAgent } from './agents/validation-agent.js';
import { PerformanceLedger } from './ledger/mongodb-client.js';

export class PerformanceOrchestrator {
  private novaOrchestrator: NovaAgentOrchestrator;
  private captureAgent: CaptureAgent;
  private multimodalCaptureAgent: MultimodalCaptureAgent;
  private analysisAgent: AnalysisAgent;
  private translationAgent: TranslationAgent;
  private validationAgent: ValidationAgent;
  private ledger: PerformanceLedger;

  constructor() {
    this.novaOrchestrator = new NovaAgentOrchestrator({
      agentName: 'performance-ledger-agent',
      modelId: process.env.NOVA_MODEL_ID || 'us.amazon.nova-premier-v1:0',
      region: process.env.AWS_REGION || 'us-east-1',
      roleArn: process.env.NOVA_AGENT_ROLE_ARN || '',
    });

    this.captureAgent = new CaptureAgent(this.novaOrchestrator);
    this.multimodalCaptureAgent = new MultimodalCaptureAgent(this.novaOrchestrator);
    this.analysisAgent = new AnalysisAgent(this.novaOrchestrator);
    this.translationAgent = new TranslationAgent();
    this.validationAgent = new ValidationAgent(this.novaOrchestrator);
    this.ledger = new PerformanceLedger(process.env.MONGODB_URI);
  }

  async initialize(): Promise<void> {
    await this.ledger.connect(process.env.MONGODB_DB_NAME);
  }

  async processPerformance(rawSensorData: any, subtextLine: string, baseline: any) {
    // 1. Capture: Normalize sensor data
    const current = await this.captureAgent.normalizeSensorData(rawSensorData);
    const baselineNormalized = await this.captureAgent.normalizeSensorData(baseline);

    // 2. Analysis: Compute limbic delta
    const delta = await this.analysisAgent.computeLimbicDelta(current, baselineNormalized);

    // 3. Validation: Check delta validity
    const deltaValidation = await this.validationAgent.validateDelta(delta);
    if (!deltaValidation.valid) {
      throw new Error(`Invalid delta: ${deltaValidation.reason}`);
    }

    // 4. Translation: Convert to Astro-JSON
    const astroJson = this.translationAgent.translateToAstroJson(delta);

    // 5. Validation: Check Astro-JSON validity
    const astroValidation = await this.validationAgent.validateAstroJson(astroJson);
    if (!astroValidation.valid) {
      throw new Error(`Invalid Astro-JSON: ${astroValidation.reason}`);
    }

    // 6. Compliance: AB 2013 check
    const compliant = await this.validationAgent.checkAB2013Compliance({ delta, subtextLine });
    if (!compliant) {
      throw new Error('AB 2013 compliance check failed');
    }

    // 7. Commit to ledger
    await this.ledger.commitDelta(delta, subtextLine);

    return { delta, astroJson };
  }

  async processVideoFrame(frameData: {
    imageBase64: string;
    timestamp: number;
    audioFeatures?: any;
  }, baseline: any, subtextLine: string) {
    // 1. Multimodal Capture: Analyze video frame with Nova
    const current = await this.multimodalCaptureAgent.analyzeVideoFrame(frameData);
    const baselineNormalized = await this.captureAgent.normalizeSensorData(baseline);

    // 2. Analysis: Compute limbic delta
    const delta = await this.analysisAgent.computeLimbicDelta(current, baselineNormalized);

    // 3. Validation: Check delta validity
    const deltaValidation = await this.validationAgent.validateDelta(delta);
    if (!deltaValidation.valid) {
      throw new Error(`Invalid delta: ${deltaValidation.reason}`);
    }

    // 4. Translation: Convert to Astro-JSON
    const astroJson = this.translationAgent.translateToAstroJson(delta);

    // 5. Validation: Check Astro-JSON validity
    const astroValidation = await this.validationAgent.validateAstroJson(astroJson);
    if (!astroValidation.valid) {
      throw new Error(`Invalid Astro-JSON: ${astroValidation.reason}`);
    }

    // 6. Commit to ledger
    await this.ledger.commitDelta(delta, subtextLine);

    return { delta, astroJson, emotionalGradient: current.type };
  }

  async processVideoSequence(frames: Array<{
    imageBase64: string;
    timestamp: number;
    audioFeatures?: any;
  }>, baseline: any, subtextLines: string[]) {
    const results = [];
    
    for (let i = 0; i < frames.length; i++) {
      const result = await this.processVideoFrame(
        frames[i],
        i === 0 ? baseline : results[i - 1].delta.emotionalPrimitive,
        subtextLines[i] || ''
      );
      results.push(result);
    }
    
    return results;
  }

  async shutdown(): Promise<void> {
    await this.ledger.disconnect();
  }
}

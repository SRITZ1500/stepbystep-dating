import type { 
  BiologicalCost, 
  HRVMetrics, 
  RespiratoryMetrics,
  ScriptIntent,
  IntentCostDelta 
} from '../types/biometric-data.js';
import { NovaAgentOrchestrator } from './nova-agent-config.js';

export class BiologicalCostAgent {
  private orchestrator: NovaAgentOrchestrator;
  private baselineHRV?: HRVMetrics;
  private baselineRespiratory?: RespiratoryMetrics;

  constructor(orchestrator: NovaAgentOrchestrator) {
    this.orchestrator = orchestrator;
  }

  setBaseline(hrv: HRVMetrics, respiratory: RespiratoryMetrics): void {
    this.baselineHRV = hrv;
    this.baselineRespiratory = respiratory;
  }

  computeBiologicalCost(
    hrvMetrics: HRVMetrics,
    respiratoryMetrics: RespiratoryMetrics
  ): BiologicalCost {
    // Cognitive load: derived from HRV complexity and stress index
    const cognitiveLoad = Math.min(1, hrvMetrics.stressIndex / 100);

    // Emotional load: derived from sympathetic/parasympathetic balance
    const emotionalLoad = Math.min(1, Math.abs(0.5 - hrvMetrics.lfhfRatio) * 2);

    // Physical load: derived from heart rate and respiratory rate
    const physicalLoad = Math.min(1, 
      (respiratoryMetrics.rate / 30) * 0.5 + 
      (hrvMetrics.sympatheticActivity) * 0.5
    );

    // Total cost: weighted average
    const totalCost = (cognitiveLoad * 0.4 + emotionalLoad * 0.4 + physicalLoad * 0.2);

    // Recovery capacity: inverse of stress, modulated by parasympathetic activity
    const recoveryCapacity = Math.min(1, 
      (1 - hrvMetrics.stressIndex / 100) * hrvMetrics.parasympatheticActivity
    );

    // Fatigue: accumulated cost over time (would track across session)
    const fatigueLevel = Math.min(1, totalCost * (1 - recoveryCapacity));

    return {
      timestamp: new Date(),
      hrvMetrics,
      respiratoryMetrics,
      cognitiveLoad,
      emotionalLoad,
      physicalLoad,
      totalCost,
      recoveryCapacity,
      fatigueLevel,
    };
  }

  async computeIntentCostDelta(
    scriptIntent: ScriptIntent,
    biologicalCost: BiologicalCost,
    sessionId: string,
    actorId: string,
    takeNumber?: number
  ): Promise<IntentCostDelta> {
    if (!this.baselineHRV || !this.baselineRespiratory) {
      throw new Error('Baseline not set. Call setBaseline() first.');
    }

    // Calculate deltas from baseline
    const hrvDelta = biologicalCost.hrvMetrics.sdnn - this.baselineHRV.sdnn;
    const respiratoryDelta = biologicalCost.respiratoryMetrics.rate - this.baselineRespiratory.rate;
    const stressDelta = biologicalCost.hrvMetrics.stressIndex - this.baselineHRV.stressIndex;

    // Emotional alignment: does the biological response match the script intent?
    const emotionalAlignment = await this.calculateEmotionalAlignment(
      scriptIntent,
      biologicalCost
    );

    // Cost efficiency: how much biological cost for the emotional result?
    const costEfficiency = this.calculateCostEfficiency(
      scriptIntent.intendedIntensity,
      biologicalCost.totalCost
    );

    // Authenticity: is the response organic or forced?
    const authenticity = this.calculateAuthenticity(
      emotionalAlignment,
      costEfficiency,
      biologicalCost.hrvMetrics
    );

    // Performance quality metrics
    const performanceQuality = {
      technicalExecution: this.assessTechnicalExecution(biologicalCost),
      emotionalTruth: emotionalAlignment,
      sustainabilityScore: biologicalCost.recoveryCapacity,
    };

    return {
      timestamp: new Date(),
      scriptIntent,
      biologicalCost,
      delta: {
        emotionalAlignment,
        costEfficiency,
        authenticity,
        hrvDelta,
        respiratoryDelta,
        stressDelta,
      },
      performanceQuality,
      takeNumber,
      sessionId,
      actorId,
    };
  }

  private async calculateEmotionalAlignment(
    intent: ScriptIntent,
    cost: BiologicalCost
  ): Promise<number> {
    // Use Nova to analyze alignment between script intent and biological response
    const messages = [{
      role: 'user',
      content: [{
        text: `Analyze emotional alignment:
        
        Script Intent:
        - Emotion: ${intent.intendedEmotion}
        - Intensity: ${intent.intendedIntensity}
        - Valence: ${intent.intendedValence}
        - Arousal: ${intent.intendedArousal}
        
        Biological Response:
        - Stress Index: ${cost.hrvMetrics.stressIndex}
        - Sympathetic Activity: ${cost.hrvMetrics.sympatheticActivity}
        - Parasympathetic Activity: ${cost.hrvMetrics.parasympatheticActivity}
        - Respiratory Rate: ${cost.respiratoryMetrics.rate}
        
        Return alignment score from -1 (opposite) to 1 (perfectly aligned).`
      }]
    }];

    const response = await this.orchestrator.converse(messages);
    
    // Parse Nova's alignment assessment
    const alignmentMatch = response.match(/(-?\d+\.?\d*)/);
    return alignmentMatch ? parseFloat(alignmentMatch[0]) : 0;
  }

  private calculateCostEfficiency(intendedIntensity: number, actualCost: number): number {
    // Ideal: cost matches intensity
    // Efficient: low cost for high intensity
    // Inefficient: high cost for low intensity
    
    const expectedCost = intendedIntensity * 0.7; // Assume 70% cost for full intensity
    const costRatio = actualCost / (expectedCost || 0.1);
    
    // Efficiency is inverse of cost ratio, clamped to [0, 1]
    return Math.max(0, Math.min(1, 2 - costRatio));
  }

  private calculateAuthenticity(
    alignment: number,
    efficiency: number,
    hrv: HRVMetrics
  ): number {
    // Authentic performance:
    // - High emotional alignment
    // - Reasonable efficiency (not too easy, not too forced)
    // - Balanced autonomic response (not pure stress)
    
    const alignmentScore = (alignment + 1) / 2; // Convert [-1, 1] to [0, 1]
    const efficiencyScore = efficiency;
    
    // Autonomic balance: neither pure sympathetic nor pure parasympathetic
    const autonomicBalance = 1 - Math.abs(hrv.sympatheticActivity - hrv.parasympatheticActivity);
    
    return (alignmentScore * 0.5 + efficiencyScore * 0.3 + autonomicBalance * 0.2);
  }

  private assessTechnicalExecution(cost: BiologicalCost): number {
    // Technical execution: control and precision
    // - Stable HRV (not erratic)
    // - Controlled respiratory rate
    // - Manageable stress levels
    
    const hrvStability = Math.min(1, cost.hrvMetrics.rmssd / 50); // Higher RMSSD = better
    const respiratoryControl = 1 - Math.abs(cost.respiratoryMetrics.rate - 15) / 30;
    const stressManagement = 1 - (cost.hrvMetrics.stressIndex / 100);
    
    return (hrvStability * 0.4 + respiratoryControl * 0.3 + stressManagement * 0.3);
  }

  generateInsights(delta: IntentCostDelta): string[] {
    const insights: string[] = [];

    // Alignment insights
    if (delta.delta.emotionalAlignment < -0.3) {
      insights.push('⚠️ Biological response contradicts script intent');
    } else if (delta.delta.emotionalAlignment > 0.7) {
      insights.push('✓ Strong emotional alignment with script');
    }

    // Cost efficiency insights
    if (delta.delta.costEfficiency < 0.4) {
      insights.push('⚠️ High biological cost for result - may not be sustainable');
    } else if (delta.delta.costEfficiency > 0.8) {
      insights.push('✓ Efficient performance - low cost, high impact');
    }

    // Authenticity insights
    if (delta.delta.authenticity < 0.4) {
      insights.push('⚠️ Performance may feel forced or inauthentic');
    } else if (delta.delta.authenticity > 0.7) {
      insights.push('✓ Authentic, organic performance');
    }

    // HRV insights
    if (delta.delta.hrvDelta < -20) {
      insights.push('📉 Significant HRV decrease - high stress response');
    } else if (delta.delta.hrvDelta > 20) {
      insights.push('📈 HRV increase - relaxed or engaged state');
    }

    // Recovery insights
    if (delta.biologicalCost.recoveryCapacity < 0.3) {
      insights.push('🔴 Low recovery capacity - consider break');
    } else if (delta.biologicalCost.fatigueLevel > 0.7) {
      insights.push('🔴 High fatigue - performance quality may degrade');
    }

    return insights;
  }
}

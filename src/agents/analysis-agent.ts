import type { EmotionalPrimitive, LimbicDelta } from '../types/emotional-primitives.js';
import { NovaAgentOrchestrator } from './nova-agent-config.js';

export class AnalysisAgent {
  private orchestrator: NovaAgentOrchestrator;

  constructor(orchestrator: NovaAgentOrchestrator) {
    this.orchestrator = orchestrator;
  }

  async computeLimbicDelta(
    current: EmotionalPrimitive,
    baseline: EmotionalPrimitive
  ): Promise<LimbicDelta> {
    const delta = {
      // Core deltas
      pupilDiameter: current.measurements.pupilDiameter - baseline.measurements.pupilDiameter,
      breathRate: current.measurements.breathRate - baseline.measurements.breathRate,
      gazeAngle: current.measurements.gazeAngle - baseline.measurements.gazeAngle,
      
      // Extended deltas
      blinkRate: this.safeDelta(current.measurements.blinkRate, baseline.measurements.blinkRate),
      eyebrowPosition: this.safeDelta(current.measurements.eyebrowPosition, baseline.measurements.eyebrowPosition),
      mouthCurvature: this.safeDelta(current.measurements.mouthCurvature, baseline.measurements.mouthCurvature),
      jawTension: this.safeDelta(current.measurements.jawTension, baseline.measurements.jawTension),
      breathDepth: this.safeDelta(current.measurements.breathDepth, baseline.measurements.breathDepth),
      chestVolume: this.safeDelta(current.measurements.chestVolume, baseline.measurements.chestVolume),
      forwardLean: this.safeDelta(current.measurements.forwardLean, baseline.measurements.forwardLean),
      shoulderTension: this.safeDelta(current.measurements.shoulderTension, baseline.measurements.shoulderTension),
      spineAlignment: this.safeDelta(current.measurements.spineAlignment, baseline.measurements.spineAlignment),
      headTilt: this.safeDelta(current.measurements.headTilt, baseline.measurements.headTilt),
      handTremor: this.safeDelta(current.measurements.handTremor, baseline.measurements.handTremor),
      fidgetingRate: this.safeDelta(current.measurements.fidgetingRate, baseline.measurements.fidgetingRate),
      gestureAmplitude: this.safeDelta(current.measurements.gestureAmplitude, baseline.measurements.gestureAmplitude),
      vocalPitch: this.safeDelta(current.measurements.vocalPitch, baseline.measurements.vocalPitch),
      vocalVolume: this.safeDelta(current.measurements.vocalVolume, baseline.measurements.vocalVolume),
      speechRate: this.safeDelta(current.measurements.speechRate, baseline.measurements.speechRate),
      vocalTremor: this.safeDelta(current.measurements.vocalTremor, baseline.measurements.vocalTremor),
    };

    // Compute high-dimensional Euclidean distance
    const magnitude = Math.sqrt(
      Math.pow(delta.pupilDiameter, 2) +
      Math.pow(delta.breathRate / 10, 2) +
      Math.pow(delta.gazeAngle / 45, 2) +
      Math.pow(delta.eyebrowPosition || 0, 2) +
      Math.pow(delta.mouthCurvature || 0, 2) +
      Math.pow(delta.shoulderTension || 0, 2) +
      Math.pow(delta.spineAlignment || 0, 2)
    );

    return {
      emotionalPrimitive: current,
      baseline,
      delta,
      magnitude,
      emotionalTrajectory: {
        previousEmotion: baseline.type,
        transitionSpeed: this.calculateTransitionSpeed(current, baseline),
        stability: this.calculateStability(current, baseline),
      },
    };
  }

  private calculateTransitionSpeed(current: EmotionalPrimitive, baseline: EmotionalPrimitive): number {
    const timeDelta = (current.timestamp.getTime() - baseline.timestamp.getTime()) / 1000;
    return current.type !== baseline.type ? 1 / timeDelta : 0;
  }

  private calculateStability(current: EmotionalPrimitive, baseline: EmotionalPrimitive): number {
    // Measure how much the emotion is fluctuating
    const intensityDelta = Math.abs(current.intensity - baseline.intensity);
    const valenceDelta = Math.abs(current.valence - baseline.valence);
    const arousalDelta = Math.abs(current.arousal - baseline.arousal);
    
    const totalChange = (intensityDelta + valenceDelta + arousalDelta) / 3;
    return 1 - Math.min(totalChange, 1);
  }

  private safeDelta(a?: number, b?: number): number | undefined {
    if (a === undefined || b === undefined) return undefined;
    return a - b;
  }
}

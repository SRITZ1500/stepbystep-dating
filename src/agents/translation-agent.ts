import type { LimbicDelta, AstroJson } from '../types/emotional-primitives.js';

export class TranslationAgent {
  translateToAstroJson(delta: LimbicDelta): AstroJson {
    const emotion = delta.emotionalPrimitive.type;
    const intensity = delta.emotionalPrimitive.intensity;
    const valence = delta.emotionalPrimitive.valence;
    const arousal = delta.emotionalPrimitive.arousal;
    
    // Base parameters from valence-arousal model
    const servoSpeed = 0.3 + (arousal * 0.7); // 0.3-1.0 range
    const gaitCadence = 0.5 + (arousal * 0.8); // 0.5-1.3 range
    
    // Valence affects posture
    const torsoTilt = valence * 10 * intensity; // -10 to +10 degrees
    const headAngle = valence * 15 * intensity; // -15 to +15 degrees
    
    // Fine-tune based on specific emotional gradients
    const emotionModifiers = this.getEmotionModifiers(emotion);
    
    return {
      emotion: String(emotion),
      servoSpeed: Math.max(0, Math.min(1, servoSpeed * emotionModifiers.speedMultiplier)),
      torsoTilt: Math.max(-45, Math.min(45, torsoTilt + emotionModifiers.torsoOffset)),
      gaitCadence: Math.max(0, Math.min(2, gaitCadence * emotionModifiers.cadenceMultiplier)),
      headAngle: Math.max(-90, Math.min(90, headAngle + emotionModifiers.headOffset)),
    };
  }

  private getEmotionModifiers(emotion: string): {
    speedMultiplier: number;
    torsoOffset: number;
    cadenceMultiplier: number;
    headOffset: number;
  } {
    // Emotion-specific adjustments for robot embodiment
    const modifiers: Record<string, any> = {
      // High energy emotions
      ecstasy: { speedMultiplier: 1.2, torsoOffset: 5, cadenceMultiplier: 1.3, headOffset: 10 },
      rage: { speedMultiplier: 1.3, torsoOffset: 3, cadenceMultiplier: 1.4, headOffset: 0 },
      terror: { speedMultiplier: 1.5, torsoOffset: -8, cadenceMultiplier: 1.6, headOffset: -5 },
      
      // Low energy emotions
      grief: { speedMultiplier: 0.5, torsoOffset: -8, cadenceMultiplier: 0.6, headOffset: -15 },
      resignation: { speedMultiplier: 0.4, torsoOffset: -10, cadenceMultiplier: 0.5, headOffset: -20 },
      tranquility: { speedMultiplier: 0.7, torsoOffset: 0, cadenceMultiplier: 0.8, headOffset: 2 },
      
      // Complex states
      tension: { speedMultiplier: 0.8, torsoOffset: 2, cadenceMultiplier: 0.7, headOffset: -3 },
      yearning: { speedMultiplier: 0.9, torsoOffset: 8, cadenceMultiplier: 1.0, headOffset: 12 },
      defiance: { speedMultiplier: 1.1, torsoOffset: 5, cadenceMultiplier: 1.1, headOffset: 8 },
    };
    
    return modifiers[emotion] || { speedMultiplier: 1.0, torsoOffset: 0, cadenceMultiplier: 1.0, headOffset: 0 };
  }
}

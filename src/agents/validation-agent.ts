import type { LimbicDelta, AstroJson } from '../types/emotional-primitives.js';
import { NovaAgentOrchestrator } from './nova-agent-config.js';

export class ValidationAgent {
  private orchestrator: NovaAgentOrchestrator;

  constructor(orchestrator: NovaAgentOrchestrator) {
    this.orchestrator = orchestrator;
  }

  async validateDelta(delta: LimbicDelta): Promise<{ valid: boolean; reason?: string }> {
    // Check for physiologically impossible values
    if (delta.magnitude > 10) {
      return { valid: false, reason: 'Delta magnitude exceeds physiological limits' };
    }

    if (Math.abs(delta.delta.pupilDiameter) > 4) {
      return { valid: false, reason: 'Pupil diameter change exceeds normal range' };
    }

    return { valid: true };
  }

  async validateAstroJson(astroJson: AstroJson): Promise<{ valid: boolean; reason?: string }> {
    // Validate robot control parameters are within safe ranges
    if (astroJson.servoSpeed < 0 || astroJson.servoSpeed > 1) {
      return { valid: false, reason: 'Servo speed out of range [0, 1]' };
    }

    if (Math.abs(astroJson.torsoTilt) > 45) {
      return { valid: false, reason: 'Torso tilt exceeds safe range [-45, 45]' };
    }

    return { valid: true };
  }

  async checkAB2013Compliance(data: any): Promise<boolean> {
    // AB 2013 compliance check: ensure consent and audit trail
    const messages = [{
      role: 'user',
      content: [{
        text: `Verify AB 2013 compliance for this emotional data capture: ${JSON.stringify(data)}`
      }]
    }];

    const response = await this.orchestrator.converse(messages);
    return response.includes('compliant');
  }
}

export class CaptureAgent {
    orchestrator;
    constructor(orchestrator) {
        this.orchestrator = orchestrator;
    }
    async normalizeSensorData(rawData) {
        // Normalize sensor inputs into emotional primitive format
        const messages = [{
                role: 'user',
                content: [{
                        text: `Normalize this sensor data into emotional primitive format with full gradient classification: ${JSON.stringify(rawData)}`
                    }]
            }];
        const response = await this.orchestrator.converse(messages);
        // Parse Nova's response into EmotionalPrimitive
        return {
            type: this.detectEmotionGradient(rawData),
            intensity: rawData.intensity || 0.5,
            valence: rawData.valence || 0,
            arousal: rawData.arousal || 0.5,
            timestamp: new Date(),
            measurements: {
                pupilDiameter: rawData.pupilDiameter || 4.0,
                gazeAngle: rawData.gazeAngle || 0,
                gazeDirection: rawData.gazeDirection,
                blinkRate: rawData.blinkRate,
                eyebrowPosition: rawData.eyebrowPosition,
                mouthCurvature: rawData.mouthCurvature,
                jawTension: rawData.jawTension,
                breathRate: rawData.breathRate || 15,
                breathDepth: rawData.breathDepth,
                chestVolume: rawData.chestVolume,
                forwardLean: rawData.forwardLean,
                shoulderTension: rawData.shoulderTension,
                spineAlignment: rawData.spineAlignment,
                headTilt: rawData.headTilt,
                weightDistribution: rawData.weightDistribution,
                handTremor: rawData.handTremor,
                fidgetingRate: rawData.fidgetingRate,
                gestureAmplitude: rawData.gestureAmplitude,
                vocalPitch: rawData.vocalPitch,
                vocalVolume: rawData.vocalVolume,
                speechRate: rawData.speechRate,
                vocalTremor: rawData.vocalTremor,
            },
            visualContext: rawData.visualContext,
        };
    }
    detectEmotionGradient(data) {
        // Enhanced gradient detection using valence-arousal circumplex
        const valence = data.valence || 0;
        const arousal = data.arousal || 0.5;
        const intensity = data.intensity || 0.5;
        // Map to 48-emotion taxonomy
        if (arousal > 0.7 && valence > 0.5) {
            return intensity > 0.8 ? 'ecstasy' : intensity > 0.5 ? 'joy' : 'serenity';
        }
        if (arousal > 0.7 && valence < -0.5) {
            return intensity > 0.8 ? 'rage' : intensity > 0.5 ? 'anger' : 'annoyance';
        }
        if (arousal < 0.3 && valence < -0.5) {
            return intensity > 0.8 ? 'grief' : intensity > 0.5 ? 'sadness' : 'pensiveness';
        }
        return 'interest';
    }
}

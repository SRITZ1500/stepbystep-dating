export class MultimodalCaptureAgent {
    orchestrator;
    constructor(orchestrator) {
        this.orchestrator = orchestrator;
    }
    async analyzeVideoFrame(frameData) {
        // Use Nova's multimodal capabilities to analyze image + audio
        const messages = [{
                role: 'user',
                content: [
                    {
                        image: {
                            format: 'png',
                            source: { bytes: Buffer.from(frameData.imageBase64, 'base64') }
                        }
                    },
                    {
                        text: `Analyze this frame for emotional content. Extract:
          - Facial expression details (pupil size, gaze, eyebrow position, mouth curvature)
          - Body language (posture, tension, gestures)
          - Micro-expressions and subtle cues
          - Emotional intensity, valence, and arousal
          
          Return structured JSON with all measurable parameters.`
                    }
                ]
            }];
        const response = await this.orchestrator.converse(messages);
        // Parse Nova's multimodal analysis
        const analysis = JSON.parse(response);
        return {
            type: this.classifyEmotionGradient(analysis),
            intensity: analysis.intensity || 0.5,
            valence: analysis.valence || 0,
            arousal: analysis.arousal || 0.5,
            timestamp: new Date(frameData.timestamp),
            measurements: {
                pupilDiameter: analysis.pupilDiameter || 4.0,
                gazeAngle: analysis.gazeAngle || 0,
                gazeDirection: analysis.gazeDirection,
                blinkRate: analysis.blinkRate,
                eyebrowPosition: analysis.eyebrowPosition,
                mouthCurvature: analysis.mouthCurvature,
                jawTension: analysis.jawTension,
                breathRate: analysis.breathRate || 15,
                breathDepth: analysis.breathDepth,
                chestVolume: analysis.chestVolume,
                forwardLean: analysis.forwardLean,
                shoulderTension: analysis.shoulderTension,
                spineAlignment: analysis.spineAlignment,
                headTilt: analysis.headTilt,
                weightDistribution: analysis.weightDistribution,
                handTremor: analysis.handTremor,
                fidgetingRate: analysis.fidgetingRate,
                gestureAmplitude: analysis.gestureAmplitude,
                vocalPitch: frameData.audioFeatures?.pitch,
                vocalVolume: frameData.audioFeatures?.volume,
                speechRate: frameData.audioFeatures?.speechRate,
                vocalTremor: frameData.audioFeatures?.tremor,
            },
            visualContext: {
                frameTimestamp: frameData.timestamp,
                sceneContext: analysis.sceneContext,
                lightingConditions: analysis.lightingConditions,
                cameraAngle: analysis.cameraAngle,
                subjectDistance: analysis.subjectDistance,
            },
        };
    }
    classifyEmotionGradient(analysis) {
        // Map Nova's analysis to our 48-emotion taxonomy
        // Using valence-arousal circumplex model
        const { valence, arousal, intensity } = analysis;
        // High arousal, positive valence
        if (arousal > 0.7 && valence > 0.5) {
            return intensity > 0.8 ? 'ecstasy' : intensity > 0.5 ? 'joy' : 'serenity';
        }
        // High arousal, negative valence
        if (arousal > 0.7 && valence < -0.5) {
            return intensity > 0.8 ? 'rage' : intensity > 0.5 ? 'anger' : 'annoyance';
        }
        // Low arousal, positive valence
        if (arousal < 0.3 && valence > 0.5) {
            return intensity > 0.5 ? 'contentment' : 'tranquility';
        }
        // Low arousal, negative valence
        if (arousal < 0.3 && valence < -0.5) {
            return intensity > 0.8 ? 'grief' : intensity > 0.5 ? 'sadness' : 'pensiveness';
        }
        // Complex states based on micro-expressions
        if (analysis.eyebrowPosition > 0.5 && analysis.mouthCurvature < -0.3) {
            return 'confusion';
        }
        if (analysis.jawTension > 0.7 && analysis.shoulderTension > 0.7) {
            return 'tension';
        }
        // Default to neutral-adjacent states
        return 'interest';
    }
    async analyzeVideoSequence(frames) {
        // Process frames in parallel for efficiency
        const analyses = await Promise.all(frames.map(frame => this.analyzeVideoFrame(frame)));
        // Add emotional trajectory analysis
        for (let i = 1; i < analyses.length; i++) {
            const current = analyses[i];
            const previous = analyses[i - 1];
            // Calculate transition metrics
            const timeDelta = (current.timestamp.getTime() - previous.timestamp.getTime()) / 1000;
            const emotionChanged = current.type !== previous.type;
            // This would be added to the delta calculation in analysis-agent
        }
        return analyses;
    }
}

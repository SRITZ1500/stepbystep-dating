import { z } from 'zod';
// Plutchik's Wheel of Emotions + Extended Gradients
export const EmotionTypeSchema = z.enum([
    // Primary emotions
    'joy', 'trust', 'fear', 'surprise', 'sadness', 'disgust', 'anger', 'anticipation',
    // Secondary emotions (combinations)
    'love', 'submission', 'awe', 'disapproval', 'remorse', 'contempt', 'aggressiveness', 'optimism',
    // Tertiary emotions (gradients)
    'serenity', 'acceptance', 'apprehension', 'distraction', 'pensiveness', 'boredom', 'annoyance', 'interest',
    'ecstasy', 'admiration', 'terror', 'amazement', 'grief', 'loathing', 'rage', 'vigilance',
    // Complex emotional states
    'guilt', 'shame', 'pride', 'envy', 'jealousy', 'hope', 'anxiety', 'relief',
    'nostalgia', 'longing', 'confusion', 'frustration', 'determination', 'vulnerability', 'empathy', 'apathy',
    // Performance-specific states
    'tension', 'release', 'hesitation', 'conviction', 'yearning', 'resignation', 'defiance', 'surrender',
    'curiosity', 'dread', 'elation', 'melancholy', 'contentment', 'restlessness', 'tranquility', 'agitation'
]);
export const EmotionalPrimitiveSchema = z.object({
    type: EmotionTypeSchema,
    intensity: z.number().min(0).max(1), // 0 = subtle, 1 = extreme
    valence: z.number().min(-1).max(1), // -1 = negative, 0 = neutral, 1 = positive
    arousal: z.number().min(0).max(1), // 0 = calm, 1 = excited
    timestamp: z.date(),
    measurements: z.object({
        // Facial measurements
        pupilDiameter: z.number().min(2).max(8), // mm
        gazeAngle: z.number().min(-90).max(90), // degrees
        gazeDirection: z.object({
            x: z.number().min(-1).max(1),
            y: z.number().min(-1).max(1),
            z: z.number().min(-1).max(1),
        }).optional(),
        blinkRate: z.number().min(0).max(60).optional(), // blinks per minute
        eyebrowPosition: z.number().min(-1).max(1).optional(), // -1 = furrowed, 1 = raised
        mouthCurvature: z.number().min(-1).max(1).optional(), // -1 = frown, 1 = smile
        jawTension: z.number().min(0).max(1).optional(),
        // Respiratory measurements
        breathRate: z.number().min(0).max(60), // breaths per minute
        breathDepth: z.number().min(0).max(1).optional(), // 0 = shallow, 1 = deep
        chestVolume: z.number().optional(), // liters
        // Postural measurements
        forwardLean: z.number().min(-45).max(45).optional(), // degrees
        shoulderTension: z.number().min(0).max(1).optional(),
        spineAlignment: z.number().min(-1).max(1).optional(), // -1 = collapsed, 1 = extended
        headTilt: z.number().min(-45).max(45).optional(), // degrees
        weightDistribution: z.object({
            left: z.number().min(0).max(1),
            right: z.number().min(0).max(1),
        }).optional(),
        // Micro-movements
        handTremor: z.number().min(0).max(1).optional(),
        fidgetingRate: z.number().min(0).max(100).optional(), // movements per minute
        gestureAmplitude: z.number().min(0).max(1).optional(),
        // Vocal measurements (if available)
        vocalPitch: z.number().optional(), // Hz
        vocalVolume: z.number().min(0).max(1).optional(),
        speechRate: z.number().optional(), // words per minute
        vocalTremor: z.number().min(0).max(1).optional(),
    }),
    // Visual/video context
    visualContext: z.object({
        frameTimestamp: z.number().optional(), // milliseconds
        sceneContext: z.string().optional(),
        lightingConditions: z.enum(['low', 'medium', 'high', 'variable']).optional(),
        cameraAngle: z.number().optional(), // degrees
        subjectDistance: z.number().optional(), // meters
    }).optional(),
});
export const LimbicDeltaSchema = z.object({
    emotionalPrimitive: EmotionalPrimitiveSchema,
    baseline: EmotionalPrimitiveSchema,
    delta: z.object({
        // Core deltas
        pupilDiameter: z.number(),
        breathRate: z.number(),
        gazeAngle: z.number(),
        // Extended deltas
        blinkRate: z.number().optional(),
        eyebrowPosition: z.number().optional(),
        mouthCurvature: z.number().optional(),
        jawTension: z.number().optional(),
        breathDepth: z.number().optional(),
        chestVolume: z.number().optional(),
        forwardLean: z.number().optional(),
        shoulderTension: z.number().optional(),
        spineAlignment: z.number().optional(),
        headTilt: z.number().optional(),
        handTremor: z.number().optional(),
        fidgetingRate: z.number().optional(),
        gestureAmplitude: z.number().optional(),
        vocalPitch: z.number().optional(),
        vocalVolume: z.number().optional(),
        speechRate: z.number().optional(),
        vocalTremor: z.number().optional(),
    }),
    magnitude: z.number(), // Euclidean distance across all dimensions
    emotionalTrajectory: z.object({
        previousEmotion: EmotionTypeSchema.optional(),
        transitionSpeed: z.number().optional(), // emotions per second
        stability: z.number().min(0).max(1).optional(), // 0 = volatile, 1 = stable
    }).optional(),
});
export const AstroJsonSchema = z.object({
    emotion: z.string(),
    servoSpeed: z.number().min(0).max(1),
    torsoTilt: z.number().min(-45).max(45),
    gaitCadence: z.number().min(0).max(2),
    headAngle: z.number().min(-90).max(90),
});

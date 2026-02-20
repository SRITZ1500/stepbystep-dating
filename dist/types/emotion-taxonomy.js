// Comprehensive emotion taxonomy with physical correlates
export const EMOTION_TAXONOMY = {
    // Primary emotions (Plutchik's wheel)
    primary: {
        joy: {
            valence: 0.8,
            arousal: 0.7,
            physicalMarkers: {
                mouthCurvature: [0.5, 1.0],
                eyebrowPosition: [0.2, 0.6],
                pupilDiameter: [4.5, 6.0],
                breathRate: [16, 22],
            }
        },
        trust: {
            valence: 0.6,
            arousal: 0.3,
            physicalMarkers: {
                gazeDirection: 'direct',
                shoulderTension: [0.0, 0.3],
                spineAlignment: [0.5, 1.0],
            }
        },
        fear: {
            valence: -0.7,
            arousal: 0.9,
            physicalMarkers: {
                pupilDiameter: [5.5, 8.0],
                breathRate: [22, 40],
                eyebrowPosition: [0.6, 1.0],
                shoulderTension: [0.7, 1.0],
            }
        },
        surprise: {
            valence: 0.0,
            arousal: 0.8,
            physicalMarkers: {
                eyebrowPosition: [0.7, 1.0],
                mouthCurvature: [0.0, 0.3],
                blinkRate: [0, 5],
            }
        },
        sadness: {
            valence: -0.6,
            arousal: 0.2,
            physicalMarkers: {
                gazeAngle: [-30, -10],
                mouthCurvature: [-0.5, -0.2],
                breathRate: [8, 12],
                spineAlignment: [-0.5, 0.0],
            }
        },
        disgust: {
            valence: -0.7,
            arousal: 0.5,
            physicalMarkers: {
                mouthCurvature: [-0.8, -0.4],
                jawTension: [0.6, 1.0],
                gazeDirection: 'averted',
            }
        },
        anger: {
            valence: -0.6,
            arousal: 0.8,
            physicalMarkers: {
                eyebrowPosition: [-0.8, -0.4],
                jawTension: [0.7, 1.0],
                breathRate: [20, 35],
                shoulderTension: [0.7, 1.0],
            }
        },
        anticipation: {
            valence: 0.4,
            arousal: 0.7,
            physicalMarkers: {
                pupilDiameter: [5.0, 7.0],
                forwardLean: [5, 20],
                breathRate: [18, 28],
            }
        },
    },
    // Intensity gradients
    gradients: {
        joy: ['serenity', 'joy', 'ecstasy'],
        trust: ['acceptance', 'trust', 'admiration'],
        fear: ['apprehension', 'fear', 'terror'],
        surprise: ['distraction', 'surprise', 'amazement'],
        sadness: ['pensiveness', 'sadness', 'grief'],
        disgust: ['boredom', 'disgust', 'loathing'],
        anger: ['annoyance', 'anger', 'rage'],
        anticipation: ['interest', 'anticipation', 'vigilance'],
    },
    // Complex combinations
    complex: {
        love: { primary: ['joy', 'trust'], valence: 0.9, arousal: 0.6 },
        guilt: { primary: ['fear', 'sadness'], valence: -0.7, arousal: 0.5 },
        shame: { primary: ['fear', 'disgust'], valence: -0.8, arousal: 0.4 },
        pride: { primary: ['joy', 'anger'], valence: 0.7, arousal: 0.6 },
        envy: { primary: ['sadness', 'anger'], valence: -0.6, arousal: 0.6 },
        hope: { primary: ['anticipation', 'trust'], valence: 0.6, arousal: 0.5 },
        anxiety: { primary: ['fear', 'anticipation'], valence: -0.5, arousal: 0.8 },
        nostalgia: { primary: ['sadness', 'joy'], valence: 0.2, arousal: 0.3 },
        contempt: { primary: ['anger', 'disgust'], valence: -0.7, arousal: 0.5 },
        awe: { primary: ['surprise', 'fear'], valence: 0.3, arousal: 0.7 },
    },
    // Performance-specific states
    performance: {
        tension: { valence: -0.3, arousal: 0.7, markers: { shoulderTension: 0.8, jawTension: 0.7 } },
        release: { valence: 0.5, arousal: 0.3, markers: { breathDepth: 0.8, spineAlignment: 0.6 } },
        hesitation: { valence: -0.2, arousal: 0.4, markers: { fidgetingRate: 40, gestureAmplitude: 0.3 } },
        conviction: { valence: 0.6, arousal: 0.7, markers: { spineAlignment: 0.9, gazeDirection: 'direct' } },
        yearning: { valence: 0.3, arousal: 0.6, markers: { forwardLean: 15, gazeAngle: 10 } },
        resignation: { valence: -0.4, arousal: 0.2, markers: { spineAlignment: -0.3, breathDepth: 0.3 } },
        defiance: { valence: 0.2, arousal: 0.8, markers: { spineAlignment: 0.8, jawTension: 0.7 } },
        surrender: { valence: -0.3, arousal: 0.1, markers: { spineAlignment: -0.5, shoulderTension: 0.1 } },
    }
};

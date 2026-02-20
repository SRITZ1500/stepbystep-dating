import { z } from 'zod';

// Polar H10 ECG data structure
export const PolarH10DataSchema = z.object({
  timestamp: z.date(),
  heartRate: z.number().min(30).max(220), // BPM
  rrIntervals: z.array(z.number()), // R-R intervals in milliseconds
  ecgSamples: z.array(z.number()).optional(), // Raw ECG samples at 130Hz
  sampleRate: z.number().default(130), // Hz
});

// Electret microphone audio data
export const AudioDataSchema = z.object({
  timestamp: z.date(),
  samples: z.array(z.number()), // Raw audio samples
  sampleRate: z.number().default(44100), // Hz
  duration: z.number(), // milliseconds
  features: z.object({
    pitch: z.number().optional(), // Hz
    volume: z.number().min(0).max(1).optional(), // Normalized
    spectralCentroid: z.number().optional(),
    zeroCrossingRate: z.number().optional(),
    mfcc: z.array(z.number()).optional(), // Mel-frequency cepstral coefficients
  }).optional(),
});

// Heart Rate Variability metrics
export const HRVMetricsSchema = z.object({
  timestamp: z.date(),
  
  // Time-domain metrics
  sdnn: z.number(), // Standard deviation of NN intervals (ms)
  rmssd: z.number(), // Root mean square of successive differences (ms)
  pnn50: z.number().min(0).max(100), // Percentage of successive NN intervals > 50ms
  
  // Frequency-domain metrics
  lfPower: z.number(), // Low frequency power (0.04-0.15 Hz)
  hfPower: z.number(), // High frequency power (0.15-0.4 Hz)
  lfhfRatio: z.number(), // LF/HF ratio (sympathetic/parasympathetic balance)
  
  // Nonlinear metrics
  sd1: z.number().optional(), // Poincaré plot standard deviation perpendicular to identity line
  sd2: z.number().optional(), // Poincaré plot standard deviation along identity line
  
  // Derived metrics
  stressIndex: z.number().min(0).max(100), // 0 = relaxed, 100 = extreme stress
  parasympatheticActivity: z.number().min(0).max(1), // 0 = low, 1 = high
  sympatheticActivity: z.number().min(0).max(1), // 0 = low, 1 = high
});

// Respiratory metrics derived from HRV and audio
export const RespiratoryMetricsSchema = z.object({
  timestamp: z.date(),
  rate: z.number().min(0).max(60), // Breaths per minute
  depth: z.number().min(0).max(1), // 0 = shallow, 1 = deep
  regularity: z.number().min(0).max(1), // 0 = irregular, 1 = regular
  inspiratoryTime: z.number().optional(), // seconds
  expiratoryTime: z.number().optional(), // seconds
  ieRatio: z.number().optional(), // Inspiratory/Expiratory ratio
});

// Biological Cost: The physiological toll of performance
export const BiologicalCostSchema = z.object({
  timestamp: z.date(),
  
  // Core metrics
  hrvMetrics: HRVMetricsSchema,
  respiratoryMetrics: RespiratoryMetricsSchema,
  
  // Composite scores
  cognitiveLoad: z.number().min(0).max(1), // Mental effort
  emotionalLoad: z.number().min(0).max(1), // Emotional effort
  physicalLoad: z.number().min(0).max(1), // Physical effort
  totalCost: z.number().min(0).max(1), // Aggregate biological cost
  
  // Recovery metrics
  recoveryCapacity: z.number().min(0).max(1), // Ability to recover
  fatigueLevel: z.number().min(0).max(1), // Accumulated fatigue
});

// Script Intent: What the writing demands
export const ScriptIntentSchema = z.object({
  lineNumber: z.number(),
  text: z.string(),
  subtext: z.string().optional(),
  
  // Intended emotional state
  intendedEmotion: z.string(),
  intendedIntensity: z.number().min(0).max(1),
  intendedValence: z.number().min(-1).max(1),
  intendedArousal: z.number().min(0).max(1),
  
  // Dramatic context
  beatType: z.enum(['exposition', 'rising_action', 'climax', 'falling_action', 'resolution']).optional(),
  actionVerb: z.string().optional(), // What the character wants to DO
  obstacle: z.string().optional(), // What's in their way
  stakes: z.enum(['low', 'medium', 'high', 'life_or_death']).optional(),
});

// Intent-Cost Delta: The gap between what's written and what it costs
export const IntentCostDeltaSchema = z.object({
  timestamp: z.date(),
  scriptIntent: ScriptIntentSchema,
  biologicalCost: BiologicalCostSchema,
  
  // Delta metrics
  delta: z.object({
    emotionalAlignment: z.number().min(-1).max(1), // -1 = opposite, 0 = neutral, 1 = aligned
    costEfficiency: z.number().min(0).max(1), // 0 = high cost for result, 1 = efficient
    authenticity: z.number().min(0).max(1), // 0 = forced, 1 = organic
    
    // Specific deltas
    hrvDelta: z.number(), // Change in HRV from baseline
    respiratoryDelta: z.number(), // Change in respiratory rate
    stressDelta: z.number(), // Change in stress index
  }),
  
  // Performance quality indicators
  performanceQuality: z.object({
    technicalExecution: z.number().min(0).max(1),
    emotionalTruth: z.number().min(0).max(1),
    sustainabilityScore: z.number().min(0).max(1), // Can this be repeated?
  }),
  
  // Metadata
  takeNumber: z.number().optional(),
  sessionId: z.string(),
  actorId: z.string(),
});

export type PolarH10Data = z.infer<typeof PolarH10DataSchema>;
export type AudioData = z.infer<typeof AudioDataSchema>;
export type HRVMetrics = z.infer<typeof HRVMetricsSchema>;
export type RespiratoryMetrics = z.infer<typeof RespiratoryMetricsSchema>;
export type BiologicalCost = z.infer<typeof BiologicalCostSchema>;
export type ScriptIntent = z.infer<typeof ScriptIntentSchema>;
export type IntentCostDelta = z.infer<typeof IntentCostDeltaSchema>;

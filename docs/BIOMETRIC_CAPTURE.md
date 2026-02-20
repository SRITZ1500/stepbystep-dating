# Biometric Capture System

## Overview

The Biometric Capture System translates sensor data from Polar H10 ECG strap and electret microphone into Intent-Cost Delta measurements, tracking the gap between script intent and biological cost.

## Hardware Requirements

### Polar H10 ECG Strap
- **Connection**: Bluetooth Low Energy (BLE)
- **ECG Stream**: 130Hz sampling rate
- **R-R Intervals**: Real-time heart rate variability
- **Battery**: ~400 hours continuous use

### Electret Microphone
- **Purpose**: Respiratory rate detection via breathing sounds
- **Sample Rate**: 44.1kHz
- **Connection**: USB audio interface or 3.5mm jack

## Data Flow

```
Polar H10 (130Hz ECG) ──┐
                        ├──> HRV Metrics ──┐
Electret Mic (Audio) ───┤                  ├──> Biological Cost ──> Intent-Cost Delta ──> MongoDB
                        └──> Respiratory ──┘
Script Intent ──────────────────────────────────────────────────────────────────────────────┘
```

## Key Metrics

### HRV (Heart Rate Variability)
- **SDNN**: Standard deviation of R-R intervals (overall HRV)
- **RMSSD**: Root mean square of successive differences (parasympathetic activity)
- **pNN50**: Percentage of successive intervals > 50ms
- **LF/HF Ratio**: Sympathetic/parasympathetic balance
- **Stress Index**: 0-100 (inverse of HRV)

### Respiratory Metrics
- **Rate**: Breaths per minute (from audio + RSA)
- **Depth**: 0-1 (from volume variation)
- **Regularity**: 0-1 (from interval variance)

### Biological Cost
- **Cognitive Load**: Mental effort (from HRV complexity)
- **Emotional Load**: Emotional effort (from autonomic balance)
- **Physical Load**: Physical effort (from HR + respiratory rate)
- **Total Cost**: Weighted aggregate
- **Recovery Capacity**: Ability to recover (parasympathetic activity)
- **Fatigue Level**: Accumulated cost

### Intent-Cost Delta
- **Emotional Alignment**: Does biological response match script intent? (-1 to 1)
- **Cost Efficiency**: How much biological cost for the result? (0 to 1)
- **Authenticity**: Is the response organic or forced? (0 to 1)

## Usage

### 1. Initialize System

```typescript
import { BiometricOrchestrator } from './biometric-orchestrator.js';

const orchestrator = new BiometricOrchestrator('session-001', 'actor-id');
await orchestrator.initialize(); // Captures 30s baseline
```

### 2. Start Capture

```typescript
await orchestrator.startCapture();
```

### 3. Process Takes

```typescript
const scriptIntent = {
  lineNumber: 42,
  text: 'I never wanted this to happen',
  subtext: 'Grief mixed with guilt',
  intendedEmotion: 'grief',
  intendedIntensity: 0.8,
  intendedValence: -0.7,
  intendedArousal: 0.4,
  beatType: 'climax',
  actionVerb: 'confess',
  stakes: 'high',
};

const delta = await orchestrator.processTake(scriptIntent, 1);
```

### 4. Review Insights

```typescript
// Automatic insights generated
console.log(delta.insights);

// Session statistics
const stats = await orchestrator.getSessionStats();

// Fatigue detection
const fatigue = await ledger.detectFatiguePattern(actorId, sessionId);
```

## MongoDB Collections

### `intent_cost_deltas`
Primary collection tracking the gap between script intent and biological cost.

**Indexes:**
- `timestamp` (descending)
- `sessionId + timestamp`
- `actorId + timestamp`
- `scriptIntent.lineNumber`
- `delta.authenticity` (descending)

### `biological_costs`
Raw biological cost measurements.

### `script_intents`
Script line intents and dramatic context.

### `polar_h10_data`
Raw ECG data and R-R intervals from Polar H10.

### `audio_data`
Raw audio samples and extracted features from electret mic.

## Performance Quality Indicators

### Technical Execution (0-1)
- HRV stability
- Respiratory control
- Stress management

### Emotional Truth (0-1)
- Alignment with script intent
- Organic biological response

### Sustainability Score (0-1)
- Recovery capacity
- Fatigue level
- Can this be repeated?

## Fatigue Detection

System automatically monitors:
- Average fatigue level (last 5 takes)
- Recovery capacity trend
- Stress accumulation

**Recommendations:**
- `< 0.6`: Continue
- `0.6-0.8`: Warning - consider break
- `> 0.8`: STOP - mandatory break

## AB 2013 Compliance

All biometric data includes:
- Timestamp
- Session ID
- Actor ID (with consent)
- Audit trail in MongoDB

## References

- [Polar H10 SDK](https://github.com/polarofficial/polar-ble-sdk)
- [HRV Analysis Standards](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC5624990/)
- [Respiratory Sinus Arrhythmia](https://en.wikipedia.org/wiki/Respiratory_sinus_arrhythmia)

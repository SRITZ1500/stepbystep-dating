# Performance Ledger System - Design

## Architecture Philosophy: "Fresco" over "Mosaic"

### Structural Inpainting Approach
Move from scraped AI shards (Mosaic) to coherent structural generation (Fresco):
- 180-degree law: Maintain spatial consistency across camera angles
- Character persistence: Structural constraints prevent generative drift
- Temporal coherence: Frame-to-frame emotional state transitions

## System Components

### 1. Emotion Capture Layer
```
Actor Performance → Sensors → Emotional Primitives → Limbic Delta
```

**Sensors:**
- Eye tracking (pupil diameter, gaze vector)
- Respiratory monitoring (rate, depth)
- Posture tracking (skeletal angles, weight distribution)

### 2. Ledger Architecture
```
MongoDB Collections:
- performances: Session metadata
- emotional_vectors: Timestamped primitive measurements
- limbic_deltas: Computed changes from baseline
- subtext_mappings: Line-to-emotion correlations
```

### 3. Translation Layer (Project Burnham)
```
Emotional Vector → Astro-JSON Spec → Robot Control Parameters
```

**Astro-JSON Schema:**
```json
{
  "emotion": "grief",
  "servo_speed": 0.6,
  "torso_tilt": -5.2,
  "gait_cadence": 0.8,
  "head_angle": -12.0
}
```

## Nova Agents SDK Integration

### Agent Roles
- **Capture Agent**: Sensor data ingestion and normalization
- **Analysis Agent**: Limbic delta computation
- **Translation Agent**: Astro-JSON generation
- **Validation Agent**: Quality assurance and compliance

## Infrastructure Design

### Hybrid Compute Strategy
- **AWS (Front-end)**: Agent orchestration, API gateway, user interface
- **OpenClaw (Compute)**: Heavy processing on local Mac Studio clusters
- **Data Flow**: Minimize egress by processing locally, sync results only

### OpenClaw Cluster Specs
- Liquid-cooled Mac Studio nodes
- Local MongoDB replica set
- High-speed interconnect for distributed processing
- Edge compute for real-time capture

## The Business Moat

### 1. AB 2013 Compliance
- Cleanroom environment for AI training data
- Auditable consent chain
- Privacy-preserving aggregation

### 2. Last Mile Integration
- Astro/Optimus compatibility layer
- Human-to-robot emotion translation
- Physical embodiment of abstract performance

### 3. Infrastructure Advantage
- Avoid cloud egress tax
- Own the compute stack
- Vertical integration from capture to output

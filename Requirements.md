# Performance Ledger System - Requirements

## Vision
Build the "TSMC of Performance" - a version-controlled ledger bridging Writing Metadata (Why) and Performance Metadata (How) using mathematically verifiable emotional primitives.

## Core Emotional Primitives

### 48-Emotion Taxonomy
Comprehensive gradient classification based on Plutchik's wheel + performance states:

**Primary (8)**: joy, trust, fear, surprise, sadness, disgust, anger, anticipation

**Intensity Gradients (24)**: serenity→joy→ecstasy, acceptance→trust→admiration, apprehension→fear→terror, etc.

**Complex States (10)**: love, guilt, shame, pride, envy, hope, anxiety, nostalgia, contempt, awe

**Performance States (8)**: tension, release, hesitation, conviction, yearning, resignation, defiance, surrender

### Valence-Arousal-Intensity Model
Each emotion mapped to 3D space:
- **Valence**: -1 (negative) to +1 (positive)
- **Arousal**: 0 (calm) to 1 (excited)
- **Intensity**: 0 (subtle) to 1 (extreme)

### Extended Physical Measurements
- **Facial**: Pupil diameter, gaze (3D vector), blink rate, eyebrow position, mouth curvature, jaw tension
- **Respiratory**: Breath rate, depth, chest volume
- **Postural**: Forward lean, shoulder tension, spine alignment, head tilt, weight distribution
- **Micro-movements**: Hand tremor, fidgeting rate, gesture amplitude
- **Vocal**: Pitch, volume, speech rate, tremor

### Multimodal Video/Image Analysis
- Frame-by-frame emotional classification
- Temporal trajectory tracking (emotion transitions, stability)
- Visual context awareness (lighting, camera angle, distance)
- Audio-visual fusion for complete capture

### Limbic Delta Tracking
Every commit to the MongoDB ledger captures:
- Timestamp
- Subtext line reference
- Physical measurements (pupil diameter, breath rate, posture angles)
- Delta from baseline state
- Performance context

## Technical Requirements

### Data Layer
- MongoDB ledger for version-controlled performance data
- Nova Agents SDK integration for agent orchestration
- Astro-JSON spec output for robotic translation

### Compliance
- AB 2013 compliance for AI training cleanroom
- Audit trail for all emotional data capture
- Consent management system

### Infrastructure
- AWS Agent Plugins for front-end
- OpenClaw: Local Mac Studio clusters with liquid cooling
- Hybrid compute to avoid egress tax

## Success Metrics
- Sub-frame accuracy in emotion-to-physical mapping
- Reproducible performance deltas across sessions
- Robot-readable output validated by Astro/Optimus integration

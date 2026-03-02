# RecordingManager Property Tests

## Overview

This file contains property-based tests for the RecordingManager service, which orchestrates the simultaneous capture of audio, location, and biometric data during recording sessions.

## Properties Tested

### Property 1: Recording Atomicity
**Validates: Requirements 5.1, 5.2, 5.3, 12.6, 17.3**

Tests that recording operations follow all-or-nothing semantics:
- Either all three data types (audio, location, biometric) are captured successfully
- Or the entire recording is discarded with no partial data saved
- If any service fails, all services are cancelled atomically

**Test Methods:**
- `testProperty1_RecordingAtomicity_AllOrNothing()` - Verifies complete data capture or complete failure
- `testProperty1_RecordingAtomicity_FailureDiscardsAll()` - Verifies partial data is discarded on failure

### Property 2: Data Consistency
**Validates: Requirement 5.4**

Tests that audio and biometric durations are synchronized:
- Audio duration must match biometric recording duration within 1 second tolerance
- Duration validation is enforced by RecordingManager
- Consistency is maintained across various recording durations

**Test Methods:**
- `testProperty2_DataConsistency_DurationMatch()` - Verifies duration matching within tolerance
- `testProperty2_DataConsistency_DurationValidation()` - Tests duration validation enforcement

### Property 6: Recording State Exclusivity
**Validates: Requirement 5.5**

Tests that concurrent recordings are prevented:
- At most one recording session can be active at any time
- Attempting to start a second recording while one is active throws an error
- Sequential recordings are allowed (exclusivity only prevents concurrent)

**Test Methods:**
- `testProperty6_RecordingStateExclusivity_NoConcurrentRecordings()` - Verifies concurrent prevention
- `testProperty6_RecordingStateExclusivity_SequentialRecordings()` - Verifies sequential recordings work

### Property 9: Service Coordination
**Validates: Requirements 5.1, 5.2, 14.1, 17.1, 17.2**

Tests that services start and stop concurrently:
- All three services (Audio, Location, Biometric) start simultaneously
- All three services stop simultaneously
- State transitions are atomic - all services transition together
- Concurrent operations are faster than sequential would be

**Test Methods:**
- `testProperty9_ServiceCoordination_ConcurrentStart()` - Verifies concurrent service startup
- `testProperty9_ServiceCoordination_ConcurrentStop()` - Verifies concurrent service shutdown
- `testProperty9_ServiceCoordination_AtomicStateTransitions()` - Verifies atomic state changes

## Test Configuration

- **Property Test Iterations:** 50 (configurable via `propertyTestIterations`)
- **Test Framework:** XCTest with async/await support
- **Permissions Required:** Microphone, Location, HealthKit (tests skip if not granted)

## Running the Tests

The tests require:
1. watchOS Simulator with HealthKit support
2. Microphone, Location, and HealthKit permissions granted
3. Tests will skip if permissions are not available

Tests use random inputs to verify properties hold across many scenarios:
- Random prompt selection
- Random recording durations (3-10 seconds)
- Multiple iterations to catch edge cases

## Test Patterns

Each property test follows this pattern:
1. Request necessary permissions (skip if denied)
2. Generate random valid inputs
3. Execute recording operations
4. Verify property invariants hold
5. Clean up resources (audio files, state)
6. Repeat for multiple iterations

## Notes

- Tests include cleanup of temporary audio files
- Small delays between iterations prevent resource contention
- Tests verify both success and failure paths
- Atomic operations are verified by checking all service states together

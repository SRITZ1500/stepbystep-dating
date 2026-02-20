import { MongoClient, Db, Collection } from 'mongodb';
import type { 
  IntentCostDelta, 
  BiologicalCost,
  ScriptIntent,
  PolarH10Data,
  AudioData 
} from '../types/biometric-data.js';

export class BiometricLedger {
  private client: MongoClient;
  private db: Db | null = null;

  constructor(uri: string = 'mongodb://localhost:27017') {
    this.client = new MongoClient(uri);
  }

  async connect(dbName: string = 'performance_ledger'): Promise<void> {
    await this.client.connect();
    this.db = this.client.db(dbName);
    await this.createIndexes();
  }

  private async createIndexes(): Promise<void> {
    if (!this.db) return;

    // Index for time-series queries
    await this.intentCostDeltas.createIndex({ timestamp: -1 });
    await this.intentCostDeltas.createIndex({ sessionId: 1, timestamp: -1 });
    await this.intentCostDeltas.createIndex({ actorId: 1, timestamp: -1 });
    
    // Index for script line lookups
    await this.intentCostDeltas.createIndex({ 'scriptIntent.lineNumber': 1 });
    
    // Index for performance quality queries
    await this.intentCostDeltas.createIndex({ 'performanceQuality.emotionalTruth': -1 });
    await this.intentCostDeltas.createIndex({ 'delta.authenticity': -1 });
  }

  async disconnect(): Promise<void> {
    await this.client.close();
  }

  // Collections
  get intentCostDeltas(): Collection<IntentCostDelta> {
    if (!this.db) throw new Error('Database not connected');
    return this.db.collection('intent_cost_deltas');
  }

  get biologicalCosts(): Collection<BiologicalCost> {
    if (!this.db) throw new Error('Database not connected');
    return this.db.collection('biological_costs');
  }

  get scriptIntents(): Collection<ScriptIntent> {
    if (!this.db) throw new Error('Database not connected');
    return this.db.collection('script_intents');
  }

  get polarH10Data(): Collection<PolarH10Data> {
    if (!this.db) throw new Error('Database not connected');
    return this.db.collection('polar_h10_data');
  }

  get audioData(): Collection<AudioData> {
    if (!this.db) throw new Error('Database not connected');
    return this.db.collection('audio_data');
  }

  // Write operations
  async commitIntentCostDelta(delta: IntentCostDelta): Promise<void> {
    await this.intentCostDeltas.insertOne(delta as any);
  }

  async commitBiologicalCost(cost: BiologicalCost): Promise<void> {
    await this.biologicalCosts.insertOne(cost as any);
  }

  async commitScriptIntent(intent: ScriptIntent): Promise<void> {
    await this.scriptIntents.insertOne(intent as any);
  }

  async commitPolarH10Data(data: PolarH10Data): Promise<void> {
    await this.polarH10Data.insertOne(data as any);
  }

  async commitAudioData(data: AudioData): Promise<void> {
    await this.audioData.insertOne(data as any);
  }

  // Query operations
  async getSessionDeltas(sessionId: string): Promise<IntentCostDelta[]> {
    return await this.intentCostDeltas
      .find({ sessionId })
      .sort({ timestamp: 1 })
      .toArray() as any;
  }

  async getActorPerformanceHistory(actorId: string, limit: number = 100): Promise<IntentCostDelta[]> {
    return await this.intentCostDeltas
      .find({ actorId })
      .sort({ timestamp: -1 })
      .limit(limit)
      .toArray() as any;
  }

  async getLinePerformances(lineNumber: number): Promise<IntentCostDelta[]> {
    return await this.intentCostDeltas
      .find({ 'scriptIntent.lineNumber': lineNumber })
      .sort({ timestamp: -1 })
      .toArray() as any;
  }

  async getHighQualityTakes(minAuthenticityScore: number = 0.7): Promise<IntentCostDelta[]> {
    return await this.intentCostDeltas
      .find({ 'delta.authenticity': { $gte: minAuthenticityScore } })
      .sort({ 'delta.authenticity': -1 })
      .toArray() as any;
  }

  async getSessionStats(sessionId: string): Promise<{
    totalTakes: number;
    avgAuthenticity: number;
    avgCostEfficiency: number;
    avgEmotionalAlignment: number;
    avgFatigueLevel: number;
    avgRecoveryCapacity: number;
  }> {
    const deltas = await this.getSessionDeltas(sessionId);
    
    if (deltas.length === 0) {
      return {
        totalTakes: 0,
        avgAuthenticity: 0,
        avgCostEfficiency: 0,
        avgEmotionalAlignment: 0,
        avgFatigueLevel: 0,
        avgRecoveryCapacity: 0,
      };
    }

    return {
      totalTakes: deltas.length,
      avgAuthenticity: deltas.reduce((sum, d) => sum + d.delta.authenticity, 0) / deltas.length,
      avgCostEfficiency: deltas.reduce((sum, d) => sum + d.delta.costEfficiency, 0) / deltas.length,
      avgEmotionalAlignment: deltas.reduce((sum, d) => sum + d.delta.emotionalAlignment, 0) / deltas.length,
      avgFatigueLevel: deltas.reduce((sum, d) => sum + d.biologicalCost.fatigueLevel, 0) / deltas.length,
      avgRecoveryCapacity: deltas.reduce((sum, d) => sum + d.biologicalCost.recoveryCapacity, 0) / deltas.length,
    };
  }

  async detectFatiguePattern(actorId: string, sessionId: string): Promise<{
    isFatigued: boolean;
    fatigueLevel: number;
    recommendation: string;
  }> {
    const recentDeltas = await this.intentCostDeltas
      .find({ actorId, sessionId })
      .sort({ timestamp: -1 })
      .limit(5)
      .toArray() as any;

    if (recentDeltas.length === 0) {
      return { isFatigued: false, fatigueLevel: 0, recommendation: 'No data available' };
    }

    const avgFatigue = recentDeltas.reduce((sum: number, d: IntentCostDelta) => 
      sum + d.biologicalCost.fatigueLevel, 0) / recentDeltas.length;
    
    const avgRecovery = recentDeltas.reduce((sum: number, d: IntentCostDelta) => 
      sum + d.biologicalCost.recoveryCapacity, 0) / recentDeltas.length;

    const isFatigued = avgFatigue > 0.6 || avgRecovery < 0.4;

    let recommendation = 'Continue';
    if (avgFatigue > 0.8) {
      recommendation = 'STOP: Critical fatigue level - mandatory break required';
    } else if (avgFatigue > 0.6) {
      recommendation = 'WARNING: High fatigue - consider 10-15 minute break';
    } else if (avgRecovery < 0.4) {
      recommendation = 'CAUTION: Low recovery capacity - performance quality may degrade';
    }

    return { isFatigued, fatigueLevel: avgFatigue, recommendation };
  }
}

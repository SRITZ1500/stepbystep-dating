import { MongoClient, Db, Collection } from 'mongodb';
import type { EmotionalPrimitive, LimbicDelta } from '../types/emotional-primitives.js';

export class PerformanceLedger {
  private client: MongoClient;
  private db: Db | null = null;

  constructor(uri: string = 'mongodb://localhost:27017') {
    this.client = new MongoClient(uri);
  }

  async connect(dbName: string = 'performance_ledger'): Promise<void> {
    await this.client.connect();
    this.db = this.client.db(dbName);
  }

  async disconnect(): Promise<void> {
    await this.client.close();
  }

  get emotionalVectors(): Collection<EmotionalPrimitive> {
    if (!this.db) throw new Error('Database not connected');
    return this.db.collection('emotional_vectors');
  }

  get limbicDeltas(): Collection<LimbicDelta> {
    if (!this.db) throw new Error('Database not connected');
    return this.db.collection('limbic_deltas');
  }

  async commitDelta(delta: LimbicDelta, subtextLine: string): Promise<void> {
    if (!this.db) throw new Error('Database not connected');
    
    await this.limbicDeltas.insertOne({
      ...delta,
      subtextLine,
      committedAt: new Date(),
    } as any);
  }
}

import { MongoClient } from 'mongodb';
export class PerformanceLedger {
    client;
    db = null;
    constructor(uri = 'mongodb://localhost:27017') {
        this.client = new MongoClient(uri);
    }
    async connect(dbName = 'performance_ledger') {
        await this.client.connect();
        this.db = this.client.db(dbName);
    }
    async disconnect() {
        await this.client.close();
    }
    get emotionalVectors() {
        if (!this.db)
            throw new Error('Database not connected');
        return this.db.collection('emotional_vectors');
    }
    get limbicDeltas() {
        if (!this.db)
            throw new Error('Database not connected');
        return this.db.collection('limbic_deltas');
    }
    async commitDelta(delta, subtextLine) {
        if (!this.db)
            throw new Error('Database not connected');
        await this.limbicDeltas.insertOne({
            ...delta,
            subtextLine,
            committedAt: new Date(),
        });
    }
}

import { MongoClient } from 'mongodb';
export class BiometricLedger {
    client;
    db = null;
    constructor(uri = 'mongodb://localhost:27017') {
        this.client = new MongoClient(uri);
    }
    async connect(dbName = 'performance_ledger') {
        await this.client.connect();
        this.db = this.client.db(dbName);
        await this.createIndexes();
    }
    async createIndexes() {
        if (!this.db)
            return;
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
    async disconnect() {
        await this.client.close();
    }
    // Collections
    get intentCostDeltas() {
        if (!this.db)
            throw new Error('Database not connected');
        return this.db.collection('intent_cost_deltas');
    }
    get biologicalCosts() {
        if (!this.db)
            throw new Error('Database not connected');
        return this.db.collection('biological_costs');
    }
    get scriptIntents() {
        if (!this.db)
            throw new Error('Database not connected');
        return this.db.collection('script_intents');
    }
    get polarH10Data() {
        if (!this.db)
            throw new Error('Database not connected');
        return this.db.collection('polar_h10_data');
    }
    get audioData() {
        if (!this.db)
            throw new Error('Database not connected');
        return this.db.collection('audio_data');
    }
    // Write operations
    async commitIntentCostDelta(delta) {
        await this.intentCostDeltas.insertOne(delta);
    }
    async commitBiologicalCost(cost) {
        await this.biologicalCosts.insertOne(cost);
    }
    async commitScriptIntent(intent) {
        await this.scriptIntents.insertOne(intent);
    }
    async commitPolarH10Data(data) {
        await this.polarH10Data.insertOne(data);
    }
    async commitAudioData(data) {
        await this.audioData.insertOne(data);
    }
    // Query operations
    async getSessionDeltas(sessionId) {
        return await this.intentCostDeltas
            .find({ sessionId })
            .sort({ timestamp: 1 })
            .toArray();
    }
    async getActorPerformanceHistory(actorId, limit = 100) {
        return await this.intentCostDeltas
            .find({ actorId })
            .sort({ timestamp: -1 })
            .limit(limit)
            .toArray();
    }
    async getLinePerformances(lineNumber) {
        return await this.intentCostDeltas
            .find({ 'scriptIntent.lineNumber': lineNumber })
            .sort({ timestamp: -1 })
            .toArray();
    }
    async getHighQualityTakes(minAuthenticityScore = 0.7) {
        return await this.intentCostDeltas
            .find({ 'delta.authenticity': { $gte: minAuthenticityScore } })
            .sort({ 'delta.authenticity': -1 })
            .toArray();
    }
    async getSessionStats(sessionId) {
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
    async detectFatiguePattern(actorId, sessionId) {
        const recentDeltas = await this.intentCostDeltas
            .find({ actorId, sessionId })
            .sort({ timestamp: -1 })
            .limit(5)
            .toArray();
        if (recentDeltas.length === 0) {
            return { isFatigued: false, fatigueLevel: 0, recommendation: 'No data available' };
        }
        const avgFatigue = recentDeltas.reduce((sum, d) => sum + d.biologicalCost.fatigueLevel, 0) / recentDeltas.length;
        const avgRecovery = recentDeltas.reduce((sum, d) => sum + d.biologicalCost.recoveryCapacity, 0) / recentDeltas.length;
        const isFatigued = avgFatigue > 0.6 || avgRecovery < 0.4;
        let recommendation = 'Continue';
        if (avgFatigue > 0.8) {
            recommendation = 'STOP: Critical fatigue level - mandatory break required';
        }
        else if (avgFatigue > 0.6) {
            recommendation = 'WARNING: High fatigue - consider 10-15 minute break';
        }
        else if (avgRecovery < 0.4) {
            recommendation = 'CAUTION: Low recovery capacity - performance quality may degrade';
        }
        return { isFatigued, fatigueLevel: avgFatigue, recommendation };
    }
}

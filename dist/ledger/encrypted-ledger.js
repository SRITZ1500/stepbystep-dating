import { BiometricLedger } from './biometric-ledger.js';
import { getEncryptionManager } from '../security/encryption-manager.js';
import { CloudflareTunnel, CloudflareWorkerClient } from '../security/cloudflare-tunnel.js';
export class EncryptedLedger extends BiometricLedger {
    encryption;
    tunnel;
    workerClient;
    encryptionEnabled = true;
    constructor(uri = 'mongodb://localhost:27017') {
        super(uri);
        this.encryption = getEncryptionManager();
    }
    enableCloudflare(tunnelConfig, workerConfig) {
        if (tunnelConfig) {
            this.tunnel = new CloudflareTunnel(tunnelConfig);
        }
        if (workerConfig) {
            this.workerClient = new CloudflareWorkerClient(workerConfig);
        }
    }
    async connect(dbName = 'performance_ledger') {
        await super.connect(dbName);
        if (this.tunnel) {
            await this.tunnel.connect();
        }
    }
    async disconnect() {
        if (this.tunnel) {
            await this.tunnel.disconnect();
        }
        await super.disconnect();
    }
    // Encrypted write operations
    async commitIntentCostDelta(delta) {
        if (!this.encryptionEnabled) {
            return super.commitIntentCostDelta(delta);
        }
        // Encrypt sensitive fields
        const encrypted = this.encryptIntentCostDelta(delta);
        // Store encrypted in MongoDB
        await this.intentCostDeltas.insertOne(encrypted);
        // Optionally backup to Cloudflare KV
        if (this.workerClient) {
            const payload = this.encryption.encrypt(delta);
            const key = `delta:${delta.sessionId}:${delta.timestamp.getTime()}`;
            await this.workerClient.storeInKV(key, payload, 86400 * 30); // 30 days TTL
        }
    }
    async commitBiologicalCost(cost) {
        if (!this.encryptionEnabled) {
            return super.commitBiologicalCost(cost);
        }
        const encrypted = this.encryptBiologicalCost(cost);
        await this.biologicalCosts.insertOne(encrypted);
    }
    async commitScriptIntent(intent) {
        // Script intents are less sensitive, but encrypt subtext
        if (!this.encryptionEnabled) {
            return super.commitScriptIntent(intent);
        }
        const encrypted = {
            ...intent,
            subtext: intent.subtext ? this.encryption.encryptField(intent.subtext) : undefined,
        };
        await this.scriptIntents.insertOne(encrypted);
    }
    // Encrypted read operations
    async getSessionDeltas(sessionId) {
        const encrypted = await super.getSessionDeltas(sessionId);
        if (!this.encryptionEnabled) {
            return encrypted;
        }
        return encrypted.map(delta => this.decryptIntentCostDelta(delta));
    }
    async getActorPerformanceHistory(actorId, limit = 100) {
        // Hash actor ID for privacy
        const hashedActorId = this.encryption.hash(actorId);
        const encrypted = await super.getActorPerformanceHistory(hashedActorId, limit);
        if (!this.encryptionEnabled) {
            return encrypted;
        }
        return encrypted.map(delta => this.decryptIntentCostDelta(delta));
    }
    // Encryption helpers
    encryptIntentCostDelta(delta) {
        return {
            ...delta,
            // Hash actor ID for de-identification
            actorId: this.encryption.hash(delta.actorId),
            // Encrypt biometric data
            biologicalCost: this.encryptBiologicalCost(delta.biologicalCost),
            // Encrypt script subtext
            scriptIntent: {
                ...delta.scriptIntent,
                subtext: delta.scriptIntent.subtext
                    ? this.encryption.encryptField(delta.scriptIntent.subtext)
                    : undefined,
            },
            // Add encryption metadata
            _encrypted: true,
            _encryptionKeyId: this.encryption['keyId'],
            _encryptionTimestamp: Date.now(),
        };
    }
    decryptIntentCostDelta(encrypted) {
        if (!encrypted._encrypted) {
            return encrypted;
        }
        return {
            ...encrypted,
            biologicalCost: this.decryptBiologicalCost(encrypted.biologicalCost),
            scriptIntent: {
                ...encrypted.scriptIntent,
                subtext: encrypted.scriptIntent.subtext
                    ? this.encryption.decryptField(encrypted.scriptIntent.subtext)
                    : undefined,
            },
        };
    }
    encryptBiologicalCost(cost) {
        // Encrypt HRV metrics (PHI - Protected Health Information)
        const hrvEncrypted = this.encryption.encryptField(JSON.stringify(cost.hrvMetrics));
        const respiratoryEncrypted = this.encryption.encryptField(JSON.stringify(cost.respiratoryMetrics));
        return {
            ...cost,
            hrvMetrics: hrvEncrypted,
            respiratoryMetrics: respiratoryEncrypted,
            _encrypted: true,
        };
    }
    decryptBiologicalCost(encrypted) {
        if (!encrypted._encrypted) {
            return encrypted;
        }
        return {
            ...encrypted,
            hrvMetrics: JSON.parse(this.encryption.decryptField(encrypted.hrvMetrics)),
            respiratoryMetrics: JSON.parse(this.encryption.decryptField(encrypted.respiratoryMetrics)),
        };
    }
    // Cloudflare Tunnel operations
    async syncToCloudflare(sessionId) {
        if (!this.tunnel) {
            throw new Error('Cloudflare Tunnel not configured');
        }
        const deltas = await this.getSessionDeltas(sessionId);
        for (const delta of deltas) {
            const payload = this.encryption.encrypt(delta);
            await this.tunnel.sendEncrypted('/api/sync', payload);
        }
        console.log(`✓ Synced ${deltas.length} deltas to Cloudflare`);
    }
    async exportEncrypted(sessionId) {
        const deltas = await this.getSessionDeltas(sessionId);
        const encrypted = this.encryption.encrypt(deltas);
        // Export as encrypted JSON
        return Buffer.from(JSON.stringify(encrypted), 'utf8');
    }
    async importEncrypted(encryptedData) {
        const encrypted = JSON.parse(encryptedData.toString('utf8'));
        const deltas = this.encryption.decrypt(encrypted);
        for (const delta of deltas) {
            await this.commitIntentCostDelta(delta);
        }
        console.log(`✓ Imported ${deltas.length} encrypted deltas`);
    }
    // Compliance and audit
    async generateAuditLog(sessionId) {
        const deltas = await super.getSessionDeltas(sessionId);
        return deltas.map(delta => ({
            timestamp: delta.timestamp,
            sessionId: delta.sessionId,
            actorIdHash: this.encryption.hash(delta.actorId),
            lineNumber: delta.scriptIntent.lineNumber,
            takeNumber: delta.takeNumber,
            encrypted: delta._encrypted || false,
            keyId: delta._encryptionKeyId,
        }));
    }
}

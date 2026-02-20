import { BiometricLedger } from './biometric-ledger.js';
import { EncryptionManager, getEncryptionManager } from '../security/encryption-manager.js';
import { CloudflareTunnel, CloudflareWorkerClient } from '../security/cloudflare-tunnel.js';
import type { IntentCostDelta, BiologicalCost, ScriptIntent } from '../types/biometric-data.js';

export class EncryptedLedger extends BiometricLedger {
  private encryption: EncryptionManager;
  private tunnel?: CloudflareTunnel;
  private workerClient?: CloudflareWorkerClient;
  private encryptionEnabled: boolean = true;

  constructor(uri: string = 'mongodb://localhost:27017') {
    super(uri);
    this.encryption = getEncryptionManager();
  }

  enableCloudflare(
    tunnelConfig?: any,
    workerConfig?: any
  ): void {
    if (tunnelConfig) {
      this.tunnel = new CloudflareTunnel(tunnelConfig);
    }
    
    if (workerConfig) {
      this.workerClient = new CloudflareWorkerClient(workerConfig);
    }
  }

  async connect(dbName: string = 'performance_ledger'): Promise<void> {
    await super.connect(dbName);
    
    if (this.tunnel) {
      await this.tunnel.connect();
    }
  }

  async disconnect(): Promise<void> {
    if (this.tunnel) {
      await this.tunnel.disconnect();
    }
    await super.disconnect();
  }

  // Encrypted write operations
  async commitIntentCostDelta(delta: IntentCostDelta): Promise<void> {
    if (!this.encryptionEnabled) {
      return super.commitIntentCostDelta(delta);
    }

    // Encrypt sensitive fields
    const encrypted = this.encryptIntentCostDelta(delta);
    
    // Store encrypted in MongoDB
    await this.intentCostDeltas.insertOne(encrypted as any);
    
    // Optionally backup to Cloudflare KV
    if (this.workerClient) {
      const payload = this.encryption.encrypt(delta);
      const key = `delta:${delta.sessionId}:${delta.timestamp.getTime()}`;
      await this.workerClient.storeInKV(key, payload, 86400 * 30); // 30 days TTL
    }
  }

  async commitBiologicalCost(cost: BiologicalCost): Promise<void> {
    if (!this.encryptionEnabled) {
      return super.commitBiologicalCost(cost);
    }

    const encrypted = this.encryptBiologicalCost(cost);
    await this.biologicalCosts.insertOne(encrypted as any);
  }

  async commitScriptIntent(intent: ScriptIntent): Promise<void> {
    // Script intents are less sensitive, but encrypt subtext
    if (!this.encryptionEnabled) {
      return super.commitScriptIntent(intent);
    }

    const encrypted = {
      ...intent,
      subtext: intent.subtext ? this.encryption.encryptField(intent.subtext) : undefined,
    };
    
    await this.scriptIntents.insertOne(encrypted as any);
  }

  // Encrypted read operations
  async getSessionDeltas(sessionId: string): Promise<IntentCostDelta[]> {
    const encrypted = await super.getSessionDeltas(sessionId);
    
    if (!this.encryptionEnabled) {
      return encrypted;
    }

    return encrypted.map(delta => this.decryptIntentCostDelta(delta));
  }

  async getActorPerformanceHistory(actorId: string, limit: number = 100): Promise<IntentCostDelta[]> {
    // Hash actor ID for privacy
    const hashedActorId = this.encryption.hash(actorId);
    const encrypted = await super.getActorPerformanceHistory(hashedActorId, limit);
    
    if (!this.encryptionEnabled) {
      return encrypted;
    }

    return encrypted.map(delta => this.decryptIntentCostDelta(delta));
  }

  // Encryption helpers
  private encryptIntentCostDelta(delta: IntentCostDelta): any {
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

  private decryptIntentCostDelta(encrypted: any): IntentCostDelta {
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

  private encryptBiologicalCost(cost: BiologicalCost): any {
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

  private decryptBiologicalCost(encrypted: any): BiologicalCost {
    if (!encrypted._encrypted) {
      return encrypted;
    }

    return {
      ...encrypted,
      hrvMetrics: JSON.parse(this.encryption.decryptField(encrypted.hrvMetrics) as string),
      respiratoryMetrics: JSON.parse(this.encryption.decryptField(encrypted.respiratoryMetrics) as string),
    };
  }

  // Cloudflare Tunnel operations
  async syncToCloudflare(sessionId: string): Promise<void> {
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

  async exportEncrypted(sessionId: string): Promise<Buffer> {
    const deltas = await this.getSessionDeltas(sessionId);
    const encrypted = this.encryption.encrypt(deltas);
    
    // Export as encrypted JSON
    return Buffer.from(JSON.stringify(encrypted), 'utf8');
  }

  async importEncrypted(encryptedData: Buffer): Promise<void> {
    const encrypted = JSON.parse(encryptedData.toString('utf8'));
    const deltas = this.encryption.decrypt(encrypted) as IntentCostDelta[];
    
    for (const delta of deltas) {
      await this.commitIntentCostDelta(delta);
    }
    
    console.log(`✓ Imported ${deltas.length} encrypted deltas`);
  }

  // Compliance and audit
  async generateAuditLog(sessionId: string): Promise<any[]> {
    const deltas = await super.getSessionDeltas(sessionId);
    
    return deltas.map(delta => ({
      timestamp: delta.timestamp,
      sessionId: delta.sessionId,
      actorIdHash: this.encryption.hash(delta.actorId),
      lineNumber: delta.scriptIntent.lineNumber,
      takeNumber: delta.takeNumber,
      encrypted: (delta as any)._encrypted || false,
      keyId: (delta as any)._encryptionKeyId,
    }));
  }
}

import crypto from 'crypto';

export interface EncryptedPayload {
  ciphertext: string;
  iv: string;
  authTag: string;
  keyId: string;
  algorithm: string;
  timestamp: number;
}

export class EncryptionManager {
  private algorithm: string = 'aes-256-gcm';
  private keyId: string;
  private masterKey: Buffer;

  constructor(keyId: string = 'default') {
    this.keyId = keyId;
    
    // In production, retrieve from Cloudflare Workers KV or Secrets
    const keyHex = process.env.ENCRYPTION_MASTER_KEY || this.generateKey();
    this.masterKey = Buffer.from(keyHex, 'hex');
  }

  private generateKey(): string {
    // Generate 256-bit key
    return crypto.randomBytes(32).toString('hex');
  }

  encrypt(data: any): EncryptedPayload {
    // Serialize data
    const plaintext = JSON.stringify(data);
    
    // Generate random IV (12 bytes for GCM)
    const iv = crypto.randomBytes(12);
    
    // Create cipher
    const cipher = crypto.createCipheriv(this.algorithm, this.masterKey, iv) as crypto.CipherGCM;
    
    // Encrypt
    let ciphertext = cipher.update(plaintext, 'utf8', 'hex');
    ciphertext += cipher.final('hex');
    
    // Get auth tag
    const authTag = cipher.getAuthTag();
    
    return {
      ciphertext,
      iv: iv.toString('hex'),
      authTag: authTag.toString('hex'),
      keyId: this.keyId,
      algorithm: this.algorithm,
      timestamp: Date.now(),
    };
  }

  decrypt(payload: EncryptedPayload): any {
    // Verify key ID
    if (payload.keyId !== this.keyId) {
      throw new Error(`Key mismatch: expected ${this.keyId}, got ${payload.keyId}`);
    }
    
    // Create decipher
    const decipher = crypto.createDecipheriv(
      payload.algorithm,
      this.masterKey,
      Buffer.from(payload.iv, 'hex')
    ) as crypto.DecipherGCM;
    
    // Set auth tag
    decipher.setAuthTag(Buffer.from(payload.authTag, 'hex'));
    
    // Decrypt
    let plaintext = decipher.update(payload.ciphertext, 'hex', 'utf8');
    plaintext += decipher.final('utf8');
    
    return JSON.parse(plaintext);
  }

  encryptField(value: string | number): string {
    // Field-level encryption for sensitive data
    const payload = this.encrypt({ value });
    return JSON.stringify(payload);
  }

  decryptField(encrypted: string): string | number {
    const payload = JSON.parse(encrypted) as EncryptedPayload;
    const decrypted = this.decrypt(payload);
    return decrypted.value;
  }

  hash(data: string): string {
    // One-way hash for actor IDs (HIPAA-style de-identification)
    return crypto.createHash('sha256').update(data).digest('hex');
  }

  generateSessionKey(): string {
    // Generate ephemeral session key
    return crypto.randomBytes(32).toString('hex');
  }
}

// Singleton instance
let encryptionManager: EncryptionManager | null = null;

export function getEncryptionManager(keyId?: string): EncryptionManager {
  if (!encryptionManager) {
    encryptionManager = new EncryptionManager(keyId);
  }
  return encryptionManager;
}

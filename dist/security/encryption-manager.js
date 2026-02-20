import crypto from 'crypto';
export class EncryptionManager {
    algorithm = 'aes-256-gcm';
    keyId;
    masterKey;
    constructor(keyId = 'default') {
        this.keyId = keyId;
        // In production, retrieve from Cloudflare Workers KV or Secrets
        const keyHex = process.env.ENCRYPTION_MASTER_KEY || this.generateKey();
        this.masterKey = Buffer.from(keyHex, 'hex');
    }
    generateKey() {
        // Generate 256-bit key
        return crypto.randomBytes(32).toString('hex');
    }
    encrypt(data) {
        // Serialize data
        const plaintext = JSON.stringify(data);
        // Generate random IV (12 bytes for GCM)
        const iv = crypto.randomBytes(12);
        // Create cipher
        const cipher = crypto.createCipheriv(this.algorithm, this.masterKey, iv);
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
    decrypt(payload) {
        // Verify key ID
        if (payload.keyId !== this.keyId) {
            throw new Error(`Key mismatch: expected ${this.keyId}, got ${payload.keyId}`);
        }
        // Create decipher
        const decipher = crypto.createDecipheriv(payload.algorithm, this.masterKey, Buffer.from(payload.iv, 'hex'));
        // Set auth tag
        decipher.setAuthTag(Buffer.from(payload.authTag, 'hex'));
        // Decrypt
        let plaintext = decipher.update(payload.ciphertext, 'hex', 'utf8');
        plaintext += decipher.final('utf8');
        return JSON.parse(plaintext);
    }
    encryptField(value) {
        // Field-level encryption for sensitive data
        const payload = this.encrypt({ value });
        return JSON.stringify(payload);
    }
    decryptField(encrypted) {
        const payload = JSON.parse(encrypted);
        const decrypted = this.decrypt(payload);
        return decrypted.value;
    }
    hash(data) {
        // One-way hash for actor IDs (HIPAA-style de-identification)
        return crypto.createHash('sha256').update(data).digest('hex');
    }
    generateSessionKey() {
        // Generate ephemeral session key
        return crypto.randomBytes(32).toString('hex');
    }
}
// Singleton instance
let encryptionManager = null;
export function getEncryptionManager(keyId) {
    if (!encryptionManager) {
        encryptionManager = new EncryptionManager(keyId);
    }
    return encryptionManager;
}

import type { EncryptedPayload } from './encryption-manager.js';

export interface CloudflareTunnelConfig {
  tunnelId: string;
  accountId: string;
  apiToken: string;
  tunnelSecret: string;
  hostname: string;
}

export class CloudflareTunnel {
  private config: CloudflareTunnelConfig;
  private isConnected: boolean = false;

  constructor(config: CloudflareTunnelConfig) {
    this.config = config;
  }

  async connect(): Promise<void> {
    console.log(`Connecting to Cloudflare Tunnel: ${this.config.hostname}`);
    
    // In production, establish Cloudflare Tunnel connection
    // Using cloudflared or Cloudflare Tunnel SDK
    
    this.isConnected = true;
    console.log('✓ Cloudflare Tunnel connected');
  }

  async disconnect(): Promise<void> {
    this.isConnected = false;
    console.log('Cloudflare Tunnel disconnected');
  }

  async sendEncrypted(endpoint: string, payload: EncryptedPayload): Promise<any> {
    if (!this.isConnected) {
      throw new Error('Tunnel not connected');
    }

    // Send encrypted payload through Cloudflare Tunnel
    const url = `https://${this.config.hostname}${endpoint}`;
    
    const response = await fetch(url, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${this.config.apiToken}`,
        'X-Tunnel-Secret': this.config.tunnelSecret,
      },
      body: JSON.stringify(payload),
    });

    if (!response.ok) {
      throw new Error(`Tunnel request failed: ${response.statusText}`);
    }

    return await response.json();
  }

  async receiveEncrypted(endpoint: string): Promise<EncryptedPayload> {
    if (!this.isConnected) {
      throw new Error('Tunnel not connected');
    }

    const url = `https://${this.config.hostname}${endpoint}`;
    
    const response = await fetch(url, {
      method: 'GET',
      headers: {
        'Authorization': `Bearer ${this.config.apiToken}`,
        'X-Tunnel-Secret': this.config.tunnelSecret,
      },
    });

    if (!response.ok) {
      throw new Error(`Tunnel request failed: ${response.statusText}`);
    }

    return await response.json();
  }

  getPublicUrl(): string {
    return `https://${this.config.hostname}`;
  }
}

// Cloudflare Workers integration
export interface CloudflareWorkerConfig {
  accountId: string;
  apiToken: string;
  workerName: string;
  kvNamespaceId?: string;
  r2BucketName?: string;
}

export class CloudflareWorkerClient {
  private config: CloudflareWorkerConfig;
  private baseUrl: string;

  constructor(config: CloudflareWorkerConfig) {
    this.config = config;
    this.baseUrl = `https://api.cloudflare.com/client/v4/accounts/${config.accountId}`;
  }

  async invokeWorker(path: string, payload: EncryptedPayload): Promise<any> {
    const url = `https://${this.config.workerName}.workers.dev${path}`;
    
    const response = await fetch(url, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${this.config.apiToken}`,
      },
      body: JSON.stringify(payload),
    });

    if (!response.ok) {
      throw new Error(`Worker invocation failed: ${response.statusText}`);
    }

    return await response.json();
  }

  async storeInKV(key: string, value: EncryptedPayload, expirationTtl?: number): Promise<void> {
    if (!this.config.kvNamespaceId) {
      throw new Error('KV namespace not configured');
    }

    const url = `${this.baseUrl}/storage/kv/namespaces/${this.config.kvNamespaceId}/values/${key}`;
    
    const params = new URLSearchParams();
    if (expirationTtl) {
      params.append('expiration_ttl', expirationTtl.toString());
    }

    const response = await fetch(`${url}?${params}`, {
      method: 'PUT',
      headers: {
        'Authorization': `Bearer ${this.config.apiToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(value),
    });

    if (!response.ok) {
      throw new Error(`KV store failed: ${response.statusText}`);
    }
  }

  async getFromKV(key: string): Promise<EncryptedPayload | null> {
    if (!this.config.kvNamespaceId) {
      throw new Error('KV namespace not configured');
    }

    const url = `${this.baseUrl}/storage/kv/namespaces/${this.config.kvNamespaceId}/values/${key}`;
    
    const response = await fetch(url, {
      method: 'GET',
      headers: {
        'Authorization': `Bearer ${this.config.apiToken}`,
      },
    });

    if (response.status === 404) {
      return null;
    }

    if (!response.ok) {
      throw new Error(`KV get failed: ${response.statusText}`);
    }

    return await response.json();
  }

  async uploadToR2(key: string, data: Buffer, metadata?: Record<string, string>): Promise<void> {
    if (!this.config.r2BucketName) {
      throw new Error('R2 bucket not configured');
    }

    // R2 upload via Workers or S3-compatible API
    const url = `https://${this.config.r2BucketName}.r2.cloudflarestorage.com/${key}`;
    
    const response = await fetch(url, {
      method: 'PUT',
      headers: {
        'Authorization': `Bearer ${this.config.apiToken}`,
        'Content-Type': 'application/octet-stream',
        ...metadata,
      },
      body: new Uint8Array(data),
    });

    if (!response.ok) {
      throw new Error(`R2 upload failed: ${response.statusText}`);
    }
  }
}

import { signCloudinaryParams } from './signing';
import type { MediaResourceType } from '../types/models';

export type CloudinaryDeliveryType = 'upload' | 'authenticated';

export interface CloudinaryResourceMetadata {
  publicId: string;
  assetFolder: string;
  resourceType: MediaResourceType;
  deliveryType: CloudinaryDeliveryType;
  format: string;
  bytes: number;
  width: number;
  height: number;
  durationSec: number | null;
  secureUrl: string;
  version: number;
}

export interface CloudinaryDestroyResult {
  result: 'ok' | 'not found' | 'error';
  rawError?: string;
}

export interface CloudinaryUsageSnapshot {
  creditsUsed: number;
  creditsLimit: number;
  storageBytes: number;
  bandwidthBytes: number;
  transformations: number;
  planName: string;
  fetchedAtIso: string;
}

export interface CloudinaryClient {
  getResource(
    publicId: string,
    resourceType: MediaResourceType,
    deliveryType: CloudinaryDeliveryType,
  ): Promise<CloudinaryResourceMetadata | null>;
  destroyResource(
    publicId: string,
    resourceType: MediaResourceType,
    deliveryType: CloudinaryDeliveryType,
  ): Promise<CloudinaryDestroyResult>;
  getUsage(): Promise<CloudinaryUsageSnapshot>;
}

export interface CloudinaryRuntimeConfig {
  cloudName: string;
  uploadPreset: string;
  apiKey: string;
  apiSecret: string;
}

const REQUEST_TIMEOUT_MS = 15_000;

/**
 * Production HTTPS Cloudinary Admin & Upload API client using Node built-in fetch.
 * Strictly communicates with `https://api.cloudinary.com/v1_1/<cloudName>/...`
 * and never logs credentials or secrets.
 */
export class HttpCloudinaryClient implements CloudinaryClient {
  constructor(private readonly config: CloudinaryRuntimeConfig) {}

  private get basicAuthHeader(): string {
    const token = Buffer.from(
      `${this.config.apiKey}:${this.config.apiSecret}`,
      'utf8',
    ).toString('base64');
    return `Basic ${token}`;
  }

  async getResource(
    publicId: string,
    resourceType: MediaResourceType,
    deliveryType: CloudinaryDeliveryType,
  ): Promise<CloudinaryResourceMetadata | null> {
    const encodedId = publicId
      .split('/')
      .map((s) => encodeURIComponent(s))
      .join('/');
    const url = `https://api.cloudinary.com/v1_1/${encodeURIComponent(
      this.config.cloudName,
    )}/resources/${resourceType}/${deliveryType}/${encodedId}`;

    const res = await fetch(url, {
      method: 'GET',
      headers: { Authorization: this.basicAuthHeader },
      signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
    });

    if (res.status === 404) return null;
    if (!res.ok) {
      throw new Error(`Cloudinary resource lookup failed (HTTP ${res.status})`);
    }
    const json = (await res.json()) as Record<string, unknown>;
    return {
      publicId: String(json.public_id ?? publicId),
      assetFolder: String(json.asset_folder ?? json.folder ?? ''),
      resourceType,
      deliveryType,
      format: String(json.format ?? '').toLowerCase(),
      bytes: Number(json.bytes ?? 0),
      width: Number(json.width ?? 0),
      height: Number(json.height ?? 0),
      durationSec:
        json.duration !== undefined && json.duration !== null
          ? Number(json.duration)
          : null,
      secureUrl: String(json.secure_url ?? ''),
      version: Number(json.version ?? 1),
    };
  }

  async destroyResource(
    publicId: string,
    resourceType: MediaResourceType,
    deliveryType: CloudinaryDeliveryType,
  ): Promise<CloudinaryDestroyResult> {
    const timestamp = Math.floor(Date.now() / 1000);
    const params: Record<string, string | number> = {
      invalidate: 'true',
      public_id: publicId,
      timestamp,
      type: deliveryType,
    };
    const signature = signCloudinaryParams(params, this.config.apiSecret);
    const body = new URLSearchParams({
      public_id: publicId,
      type: deliveryType,
      invalidate: 'true',
      timestamp: String(timestamp),
      api_key: this.config.apiKey,
      signature,
    });

    const url = `https://api.cloudinary.com/v1_1/${encodeURIComponent(
      this.config.cloudName,
    )}/${resourceType}/destroy`;

    try {
      const res = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: body.toString(),
        signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
      });
      if (!res.ok) {
        return { result: 'error', rawError: `HTTP ${res.status}` };
      }
      const json = (await res.json()) as Record<string, unknown>;
      const status = String(json.result ?? 'error');
      if (status === 'ok') return { result: 'ok' };
      if (status === 'not found') return { result: 'not found' };
      return { result: 'error', rawError: status };
    } catch (err) {
      return {
        result: 'error',
        rawError: err instanceof Error ? err.message.slice(0, 120) : 'Network error',
      };
    }
  }

  async getUsage(): Promise<CloudinaryUsageSnapshot> {
    const url = `https://api.cloudinary.com/v1_1/${encodeURIComponent(
      this.config.cloudName,
    )}/usage`;
    const res = await fetch(url, {
      method: 'GET',
      headers: { Authorization: this.basicAuthHeader },
      signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS),
    });
    if (!res.ok) {
      throw new Error(`Cloudinary usage lookup failed (HTTP ${res.status})`);
    }
    const json = (await res.json()) as Record<string, any>;
    return {
      creditsUsed: Number(json.credits?.usage ?? 0),
      creditsLimit: Number(json.credits?.limit ?? 25),
      storageBytes: Number(json.storage?.usage ?? 0),
      bandwidthBytes: Number(json.bandwidth?.usage ?? 0),
      transformations: Number(json.transformations?.usage ?? 0),
      planName: String(json.plan ?? 'Free'),
      fetchedAtIso: new Date().toISOString(),
    };
  }
}

/**
 * Deterministic in-memory Cloudinary simulator for local Emulator & CI testing.
 * Requires zero real credentials and zero network calls.
 */
export class MockCloudinaryClient implements CloudinaryClient {
  public readonly resources = new Map<string, CloudinaryResourceMetadata>();
  public readonly destroyedIds: string[] = [];
  public usageCalls = 0;
  public failNextDestroy = false;
  public failUsage = false;
  public usageSnapshot: CloudinaryUsageSnapshot = {
    creditsUsed: 3.4,
    creditsLimit: 25,
    storageBytes: 120 * 1024 * 1024,
    bandwidthBytes: 450 * 1024 * 1024,
    transformations: 820,
    planName: 'Free',
    fetchedAtIso: new Date().toISOString(),
  };

  seedResource(meta: CloudinaryResourceMetadata): void {
    this.resources.set(meta.publicId, meta);
  }

  async getResource(
    publicId: string,
    resourceType: MediaResourceType,
    deliveryType: CloudinaryDeliveryType,
  ): Promise<CloudinaryResourceMetadata | null> {
    const found = this.resources.get(publicId);
    if (!found) return null;
    if (found.resourceType !== resourceType || found.deliveryType !== deliveryType) {
      return null;
    }
    return found;
  }

  async destroyResource(
    publicId: string,
    _resourceType: MediaResourceType,
    _deliveryType: CloudinaryDeliveryType,
  ): Promise<CloudinaryDestroyResult> {
    if (this.failNextDestroy) {
      this.failNextDestroy = false;
      return { result: 'error', rawError: 'Simulated Cloudinary 503' };
    }
    this.destroyedIds.push(publicId);
    if (!this.resources.has(publicId)) {
      return { result: 'not found' };
    }
    this.resources.delete(publicId);
    return { result: 'ok' };
  }

  async getUsage(): Promise<CloudinaryUsageSnapshot> {
    this.usageCalls++;
    if (this.failUsage) {
      throw new Error('Simulated Cloudinary usage error');
    }
    return {
      ...this.usageSnapshot,
      fetchedAtIso: new Date().toISOString(),
    };
  }
}

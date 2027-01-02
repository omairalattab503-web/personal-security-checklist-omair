import { createHash, timingSafeEqual } from 'node:crypto';
import {
  CLOUDINARY_CLOUD_NAME,
  type MediaResourceType,
} from '../types/models';

const EXCLUDED_SIGN_KEYS = new Set([
  'file',
  'cloud_name',
  'resource_type',
  'api_key',
  'signature',
]);

/**
 * Generates Cloudinary SHA-1 request signature per official specification:
 * sort allowed non-empty parameters alphabetically, join as `k=v&...`,
 * append `apiSecret`, and return lowercase hex SHA-1 digest.
 */
export function signCloudinaryParams(
  params: Record<string, string | number | boolean | undefined>,
  apiSecret: string,
): string {
  const entries = Object.entries(params)
    .filter(([key, value]) => {
      if (EXCLUDED_SIGN_KEYS.has(key)) return false;
      if (value === undefined || value === null) return false;
      return String(value).length > 0;
    })
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([key, value]) => `${key}=${String(value)}`);

  const toSign = `${entries.join('&')}${apiSecret}`;
  return createHash('sha1').update(toSign, 'utf8').digest('hex');
}

/**
 * Constant-time verification of Cloudinary's upload response signature:
 * SHA-1(`public_id=${publicId}&version=${version}${apiSecret}`).
 */
export function verifyCloudinaryUploadSignature(
  publicId: string,
  version: number | string,
  receivedSignature: string,
  apiSecret: string,
): boolean {
  if (!publicId || !receivedSignature || !apiSecret) return false;
  const expected = signCloudinaryParams({ public_id: publicId, version }, apiSecret);
  const a = Buffer.from(expected, 'utf8');
  const b = Buffer.from(receivedSignature.trim().toLowerCase(), 'utf8');
  if (a.length !== b.length) return false;
  return timingSafeEqual(a, b);
}

/**
 * Safe public_id sanitizer ensuring no path traversal or unsafe control chars.
 */
export function isValidCloudinaryPublicId(publicId: string): boolean {
  if (!publicId || publicId.length > 256) return false;
  if (publicId.includes('..') || publicId.startsWith('/') || publicId.includes('\\')) {
    return false;
  }
  return /^[A-Za-z0-9/_-]+$/.test(publicId);
}

function encodePublicIdPath(publicId: string): string {
  return publicId
    .split('/')
    .map((segment) => encodeURIComponent(segment))
    .join('/');
}

export interface PublicImageDeliveryUrls {
  thumb400: string;
  card800: string;
  hero1200: string;
}

export interface PublicVideoDeliveryUrls {
  posterUrl: string;
  streamUrl: string;
}

/**
 * Locked 3-breakpoint responsive delivery URLs for public editorial media
 * (protects the Cloudinary Free Plan 25-credit monthly transformation pool).
 */
export function buildPublicImageDeliveryUrls(
  publicId: string,
  cloudName: string = CLOUDINARY_CLOUD_NAME,
): PublicImageDeliveryUrls {
  const base = `https://res.cloudinary.com/${cloudName}/image/upload`;
  const path = encodePublicIdPath(publicId);
  return {
    thumb400: `${base}/f_auto,q_auto,c_limit,w_400/${path}`,
    card800: `${base}/f_auto,q_auto,c_limit,w_800/${path}`,
    hero1200: `${base}/f_auto,q_auto,c_limit,w_1200/${path}`,
  };
}

export function buildPublicVideoDeliveryUrls(
  publicId: string,
  cloudName: string = CLOUDINARY_CLOUD_NAME,
): PublicVideoDeliveryUrls {
  const base = `https://res.cloudinary.com/${cloudName}/video/upload`;
  const path = encodePublicIdPath(publicId);
  return {
    posterUrl: `${base}/so_0,f_auto,q_auto,c_limit,w_800/${path}.jpg`,
    streamUrl: `${base}/f_auto,q_auto:good,vc_auto,w_1280/${path}`,
  };
}

/**
 * Builds a signed Cloudinary authenticated delivery URL (`s--<8-char>--`)
 * so private assets cannot be enumerated or accessed via predictable public URLs.
 * Never embeds `apiSecret` in the returned URL.
 */
export function buildSignedPrivateDeliveryUrl(
  publicId: string,
  resourceType: MediaResourceType,
  transformation: string,
  apiSecret: string,
  cloudName: string = CLOUDINARY_CLOUD_NAME,
): string {
  const cleanTransform = transformation.replace(/^\/+|\/+$/g, '');
  const encodedPath = encodePublicIdPath(publicId);
  const toSign = `${cleanTransform}/${publicId}${apiSecret}`;
  const sig = createHash('sha1')
    .update(toSign, 'utf8')
    .digest('base64url')
    .slice(0, 8);
  return `https://res.cloudinary.com/${cloudName}/${resourceType}/authenticated/s--${sig}--/${cleanTransform}/${encodedPath}`;
}

/**
 * Generates a time-limited Cloudinary Private Download API URL supported on the
 * **Free Plan** (`https://api.cloudinary.com/v1_1/<cloud>/<resourceType>/download`).
 *
 * Unlike static CDN `authenticated` URLs (`s--...--`), this endpoint strictly
 * enforces `expires_at` (UNIX seconds) server-side on every request and is not
 * CDN-cached. Never embeds `apiSecret` in the returned URL.
 */
export function buildExpiringPrivateDownloadUrl(params: {
  publicId: string;
  format: string;
  resourceType: MediaResourceType;
  deliveryType: 'authenticated' | 'private';
  apiKey: string;
  apiSecret: string;
  expiresAtSec: number;
  timestampSec?: number;
  cloudName?: string;
}): string {
  const cloudName = params.cloudName ?? CLOUDINARY_CLOUD_NAME;
  const cleanFormat = params.format.replace(/^\.+/, '').toLowerCase();
  const signTimestamp = params.timestampSec ?? params.expiresAtSec;
  const signPayload: Record<string, string | number> = {
    attachment: 'false',
    expires_at: params.expiresAtSec,
    format: cleanFormat,
    public_id: params.publicId,
    timestamp: signTimestamp,
    type: params.deliveryType,
  };
  const signature = signCloudinaryParams(signPayload, params.apiSecret);
  const qs = new URLSearchParams({
    public_id: params.publicId,
    format: cleanFormat,
    type: params.deliveryType,
    attachment: 'false',
    expires_at: String(params.expiresAtSec),
    timestamp: String(signTimestamp),
    api_key: params.apiKey,
    signature,
  });
  return `https://api.cloudinary.com/v1_1/${encodeURIComponent(
    cloudName,
  )}/${params.resourceType}/download?${qs.toString()}`;
}

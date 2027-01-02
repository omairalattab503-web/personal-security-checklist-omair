import type {
  CloudinaryDirectUploadResult,
  UploadTicketResponse,
} from './portalBackend';

export const DEFAULT_MAX_IMAGE_BYTES = 8 * 1024 * 1024; // 8 MB safe default
export const DEFAULT_MAX_VIDEO_BYTES = 50 * 1024 * 1024; // 50 MB safe default

export type DetectedMediaMime =
  | 'image/jpeg'
  | 'image/png'
  | 'image/webp'
  | 'image/avif'
  | 'video/mp4'
  | 'video/webm';

/**
 * Inspects real file header magic bytes (first 16 bytes) instead of trusting
 * filename extensions or browser-reported MIME strings.
 * Explicitly rejects SVG, HTML, executables, and unknown formats.
 */
export function inspectMagicBytes(bytes: Uint8Array): DetectedMediaMime | null {
  if (bytes.length < 4) return null;

  // JPEG: FF D8 FF
  if (bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) {
    return 'image/jpeg';
  }

  // PNG: 89 50 4E 47 0D 0A 1A 0A
  if (
    bytes.length >= 8 &&
    bytes[0] === 0x89 &&
    bytes[1] === 0x50 &&
    bytes[2] === 0x4e &&
    bytes[3] === 0x47 &&
    bytes[4] === 0x0d &&
    bytes[5] === 0x0a &&
    bytes[6] === 0x1a &&
    bytes[7] === 0x0a
  ) {
    return 'image/png';
  }

  // WebP: RIFF....WEBP
  if (
    bytes.length >= 12 &&
    bytes[0] === 0x52 &&
    bytes[1] === 0x49 &&
    bytes[2] === 0x46 &&
    bytes[3] === 0x46 &&
    bytes[8] === 0x57 &&
    bytes[9] === 0x45 &&
    bytes[10] === 0x42 &&
    bytes[11] === 0x50
  ) {
    return 'image/webp';
  }

  // WebM (EBML): 1A 45 DF A3
  if (
    bytes[0] === 0x1a &&
    bytes[1] === 0x45 &&
    bytes[2] === 0xdf &&
    bytes[3] === 0xa3
  ) {
    return 'video/webm';
  }

  // ISO BMFF (`ftyp` at offset 4..7): AVIF vs MP4
  if (
    bytes.length >= 12 &&
    bytes[4] === 0x66 &&
    bytes[5] === 0x74 &&
    bytes[6] === 0x79 &&
    bytes[7] === 0x70
  ) {
    const brand = String.fromCharCode(bytes[8], bytes[9], bytes[10], bytes[11]);
    if (brand === 'avif' || brand === 'avis') {
      return 'image/avif';
    }
    if (
      brand.startsWith('isom') ||
      brand.startsWith('iso') ||
      brand.startsWith('mp4') ||
      brand.startsWith('M4V') ||
      brand.startsWith('qt  ') ||
      brand.startsWith('avc1') ||
      brand.startsWith('dash')
    ) {
      return 'video/mp4';
    }
  }

  return null;
}

export interface MediaFileValidationResult {
  valid: boolean;
  resourceType?: 'image' | 'video';
  detectedMime?: DetectedMediaMime;
  errorCode?: 'EMPTY_FILE' | 'UNSUPPORTED_FORMAT' | 'FILE_TOO_LARGE';
  maxBytes?: number;
}

async function readHeaderBytes(file: File, length = 16): Promise<Uint8Array> {
  const slice = file.slice(0, length);
  if (typeof slice.arrayBuffer === 'function') {
    return new Uint8Array(await slice.arrayBuffer());
  }
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(new Uint8Array(reader.result as ArrayBuffer));
    reader.onerror = () => reject(reader.error ?? new Error('Failed reading file header'));
    reader.readAsArrayBuffer(slice);
  });
}

export async function validateMediaFileBeforeUpload(
  file: File,
  caps: { maxImageBytes?: number; maxVideoBytes?: number } = {},
): Promise<MediaFileValidationResult> {
  if (file.size <= 0) {
    return { valid: false, errorCode: 'EMPTY_FILE' };
  }

  const headerBytes = await readHeaderBytes(file, 16);
  const detectedMime = inspectMagicBytes(headerBytes);

  if (!detectedMime) {
    return { valid: false, errorCode: 'UNSUPPORTED_FORMAT' };
  }

  const resourceType: 'image' | 'video' = detectedMime.startsWith('video/')
    ? 'video'
    : 'image';
  const maxBytes =
    resourceType === 'image'
      ? (caps.maxImageBytes ?? DEFAULT_MAX_IMAGE_BYTES)
      : (caps.maxVideoBytes ?? DEFAULT_MAX_VIDEO_BYTES);

  if (file.size > maxBytes) {
    return {
      valid: false,
      resourceType,
      detectedMime,
      errorCode: 'FILE_TOO_LARGE',
      maxBytes,
    };
  }

  return {
    valid: true,
    resourceType,
    detectedMime,
    maxBytes,
  };
}

/**
 * Direct browser-to-Cloudinary upload using ONLY the short-lived M3 signed ticket.
 * Never handles or expects `CLOUDINARY_API_SECRET`.
 * Reports real byte progress via `XMLHttpRequest.upload.onprogress`.
 */
export function uploadToCloudinaryWithTicket(
  ticket: UploadTicketResponse,
  file: File,
  onProgress?: (percent: number) => void,
  signal?: AbortSignal,
): Promise<CloudinaryDirectUploadResult> {
  return new Promise((resolve, reject) => {
    const xhr = new XMLHttpRequest();
    const form = new FormData();
    form.append('file', file);
    form.append('api_key', ticket.apiKey);
    form.append('timestamp', String(ticket.timestamp));
    form.append('signature', ticket.signature);
    form.append('upload_preset', ticket.signedParams.upload_preset);
    form.append('asset_folder', ticket.signedParams.asset_folder);
    form.append('context', ticket.signedParams.context);
    form.append('overwrite', ticket.signedParams.overwrite);
    form.append('type', ticket.signedParams.type);
    if (ticket.signedParams.public_id) {
      form.append('public_id', ticket.signedParams.public_id);
    }

    const onAbort = () => {
      xhr.abort();
      reject(new DOMException('Upload aborted', 'AbortError'));
    };

    if (signal?.aborted) {
      onAbort();
      return;
    }
    signal?.addEventListener('abort', onAbort, { once: true });

    xhr.upload.addEventListener('progress', (e) => {
      if (e.lengthComputable && onProgress) {
        onProgress(Math.min(100, Math.round((e.loaded / e.total) * 100)));
      }
    });

    xhr.addEventListener('load', () => {
      signal?.removeEventListener('abort', onAbort);
      if (xhr.status < 200 || xhr.status >= 300) {
        reject(new Error(`Cloudinary upload failed (HTTP ${xhr.status})`));
        return;
      }
      try {
        const json = JSON.parse(xhr.responseText) as Record<string, unknown>;
        if (!json.public_id || !json.version || !json.signature) {
          reject(new Error('Incomplete Cloudinary upload response'));
          return;
        }
        onProgress?.(100);
        resolve({
          publicId: String(json.public_id),
          version:
            typeof json.version === 'number'
              ? json.version
              : String(json.version),
          signature: String(json.signature),
        });
      } catch {
        reject(new Error('Invalid Cloudinary upload response JSON'));
      }
    });

    xhr.addEventListener('error', () => {
      signal?.removeEventListener('abort', onAbort);
      reject(new Error('Network error while uploading to Cloudinary'));
    });

    xhr.open('POST', ticket.uploadUrl, true);
    xhr.send(form);
  });
}

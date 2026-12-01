import imageCompression from 'browser-image-compression';

export interface CompressedImageResult {
  base64: string;
  mimeType: string;
  originalBytes: number;
  compressedBytes: number;
}

/**
 * Compresses an image File using browser-image-compression (Web Worker + EXIF-aware).
 */
export async function compressImageFile(
  file: File,
  options: { maxDimension?: number; maxSizeMB?: number; quality?: number } = {}
): Promise<CompressedImageResult> {
  const compressedFile = await imageCompression(file, {
    maxSizeMB: options.maxSizeMB ?? 0.45,
    maxWidthOrHeight: options.maxDimension ?? 1600,
    useWebWorker: true,
    fileType: 'image/webp',
    initialQuality: options.quality ?? 0.85,
  });

  const base64 = await imageCompression.getDataUrlFromFile(compressedFile);

  return {
    base64,
    mimeType: compressedFile.type || 'image/webp',
    originalBytes: file.size,
    compressedBytes: compressedFile.size,
  };
}

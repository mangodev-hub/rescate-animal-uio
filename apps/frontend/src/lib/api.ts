export const API_URL = (import.meta.env.VITE_API_URL || '').replace(/\/$/, '');

export const getImageUrl = (url?: string) => {
  if (!url) return '';
  if (url.startsWith('http')) return normalizeLegacyImageUrl(url);
  if (url.startsWith('blob:') || url.startsWith('data:')) return url;
  return `${API_URL}${url}`;
};

const normalizeLegacyImageUrl = (url: string) => {
  try {
    const parsed = new URL(url);
    if (parsed.hostname === 'localhost' || parsed.hostname === '127.0.0.1') {
      return `${window.location.origin}${parsed.pathname}${parsed.search}`;
    }
  } catch {
    // Las rutas relativas se resuelven con getImageUrl.
  }
  return url;
};

export const readResponse = async <T,>(res: Response): Promise<T> => {
  const contentType = res.headers.get('content-type') || '';
  if (!contentType.includes('application/json')) {
    throw new Error(`El servidor no devolvió una respuesta válida (HTTP ${res.status}).`);
  }
  return res.json() as Promise<T>;
};

export const getErrorMessage = (error: unknown) =>
  error instanceof Error ? error.message : 'Ocurrió un error inesperado.';

export const getSupportedImageMimeType = async (
  file: File,
): Promise<'image/jpeg' | 'image/png' | null> => {
  if (file.type === 'image/jpeg' || file.type === 'image/jpg') return 'image/jpeg';
  if (file.type === 'image/png') return 'image/png';

  const header = new Uint8Array(await file.slice(0, 8).arrayBuffer());
  const isJpeg = header[0] === 0xff && header[1] === 0xd8 && header[2] === 0xff;
  const isPng =
    header.length >= 8 &&
    header[0] === 0x89 &&
    header[1] === 0x50 &&
    header[2] === 0x4e &&
    header[3] === 0x47 &&
    header[4] === 0x0d &&
    header[5] === 0x0a &&
    header[6] === 0x1a &&
    header[7] === 0x0a;

  if (isJpeg) return 'image/jpeg';
  if (isPng) return 'image/png';
  return null;
};

export const compressImageForUpload = (file: File): Promise<File> =>
  new Promise((resolve, reject) => {
    const image = new Image();
    const objectUrl = URL.createObjectURL(file);

    image.onload = () => {
      URL.revokeObjectURL(objectUrl);
      const maxDimension = 1600;
      const scale = Math.min(1, maxDimension / Math.max(image.naturalWidth, image.naturalHeight));
      const canvas = document.createElement('canvas');
      canvas.width = Math.max(1, Math.round(image.naturalWidth * scale));
      canvas.height = Math.max(1, Math.round(image.naturalHeight * scale));
      const context = canvas.getContext('2d');
      if (!context) {
        reject(new Error('No se pudo preparar la imagen para enviarla.'));
        return;
      }
      context.drawImage(image, 0, 0, canvas.width, canvas.height);
      canvas.toBlob((blob) => {
        if (!blob) {
          reject(new Error('No se pudo comprimir la imagen.'));
          return;
        }
        resolve(new File([blob], 'reporte.jpg', { type: 'image/jpeg' }));
      }, 'image/jpeg', 0.82);
    };
    image.onerror = () => {
      URL.revokeObjectURL(objectUrl);
      reject(new Error('No se pudo leer la imagen seleccionada.'));
    };
    image.src = objectUrl;
  });

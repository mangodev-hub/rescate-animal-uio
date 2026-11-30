import { GeocodingPort, ReverseGeocodeResult } from "../../application/ports/GeocodingPort";

interface NominatimAddress {
  suburb?: string;
  neighbourhood?: string;
  quarter?: string;
  city_district?: string;
  village?: string;
  road?: string;
  city?: string;
  town?: string;
  county?: string;
  state?: string;
}

interface NominatimResponse {
  display_name?: string;
  address?: NominatimAddress;
}

/**
 * RF04: sector aproximado con Nominatim (OpenStreetMap).
 *
 * Respeta la política de uso de Nominatim (máx. 1 petición/s): las consultas se
 * ponen en una cola con un intervalo mínimo y, si la cola se llena, se responde con
 * la estimación local en lugar de acumular peticiones. La caché tiene un tope de
 * entradas para que coordenadas distintas no puedan agotar la memoria.
 */
export class NominatimGeocodingAdapter implements GeocodingPort {
  private cache = new Map<string, { result: ReverseGeocodeResult; expiresAt: number }>();
  private readonly CACHE_TTL_MS = 60 * 60 * 1000; // 1 hora de caché
  private readonly CACHE_MAX_ENTRIES = 5_000;
  private readonly MIN_INTERVAL_MS = 1_100;
  private readonly MAX_QUEUED = 5;
  private queue: Promise<unknown> = Promise.resolve();
  private queued = 0;
  private lastRequestAt = 0;

  async reverseGeocode(latitude: number, longitude: number): Promise<ReverseGeocodeResult> {
    const cacheKey = `${latitude.toFixed(4)},${longitude.toFixed(4)}`;
    const cached = this.cache.get(cacheKey);
    if (cached && cached.expiresAt > Date.now()) {
      return cached.result;
    }
    if (this.queued >= this.MAX_QUEUED) return this.fallback(latitude, longitude);

    this.queued++;
    const task = this.queue.then(async () => {
      const wait = this.lastRequestAt + this.MIN_INTERVAL_MS - Date.now();
      if (wait > 0) await new Promise((resolve) => setTimeout(resolve, wait));
      this.lastRequestAt = Date.now();
      return this.fetchSector(latitude, longitude, cacheKey);
    });
    this.queue = task.catch(() => undefined).finally(() => this.queued--);
    return task;
  }

  private async fetchSector(
    latitude: number,
    longitude: number,
    cacheKey: string,
  ): Promise<ReverseGeocodeResult> {
    try {
      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), 4000); // 4s timeout

      const url = `https://nominatim.openstreetmap.org/reverse?lat=${encodeURIComponent(
        latitude,
      )}&lon=${encodeURIComponent(longitude)}&format=json&zoom=16&addressdetails=1`;

      const response = await fetch(url, {
        headers: {
          "User-Agent": "RescateAnimalUIO/1.0 (rescate-animal-uio-epn)",
          "Accept-Language": "es,es-EC",
        },
        signal: controller.signal,
      });

      clearTimeout(timeoutId);

      if (!response.ok) {
        throw new Error(`Nominatim HTTP ${response.status}`);
      }

      const data = (await response.json()) as NominatimResponse;
      const addr = data.address || {};

      // Priorizar nombres de sectores comunes de los barrios en Quito
      const primarySector =
        addr.suburb ||
        addr.neighbourhood ||
        addr.quarter ||
        addr.city_district ||
        addr.village ||
        addr.road ||
        "Quito";

      const secondaryContext = addr.city || addr.town || addr.county || addr.state || "Quito";

      const sector =
        primarySector.toLowerCase() !== secondaryContext.toLowerCase()
          ? `${primarySector}, ${secondaryContext}`
          : primarySector;

      const result: ReverseGeocodeResult = {
        sector: sector.trim(),
        displayName: data.display_name || sector,
      };

      this.remember(cacheKey, result);
      return result;
    } catch {
      // Fallback local robusto para Quito si falla la red o Nominatim
      return this.fallback(latitude, longitude);
    }
  }

  private remember(key: string, result: ReverseGeocodeResult) {
    if (this.cache.size >= this.CACHE_MAX_ENTRIES) {
      // Map conserva el orden de inserción: se descarta la entrada más antigua.
      const oldest = this.cache.keys().next().value;
      if (oldest !== undefined) this.cache.delete(oldest);
    }
    this.cache.set(key, { result, expiresAt: Date.now() + this.CACHE_TTL_MS });
  }

  private fallback(latitude: number, longitude: number): ReverseGeocodeResult {
    const sector = this.estimateQuitoSector(latitude, longitude);
    return { sector, displayName: `${sector}, Quito, Ecuador` };
  }

  /**
   * Estimación aproximada de zona en Quito si la red está inaccesible
   */
  private estimateQuitoSector(lat: number, lng: number): string {
    // Coordenadas aproximadas del DMQ (Distrito Metropolitano de Quito)
    // Quito se extiende longitudinalmente alrededor de -78.48 a -78.53 y latitud -0.35 a 0.05
    if (lat > -0.10 && lat < 0.05) return "Norte de Quito (Calderón / Carcelén)";
    if (lat >= -0.20 && lat <= -0.10) return "Centro Norte (La Carolina / Iñaquito)";
    if (lat >= -0.25 && lat < -0.20) return "Centro Histórico / San Juan";
    if (lat < -0.25 && lat >= -0.35) return "Sur de Quito (Quitumbe / Villaflora)";
    if (lng > -78.43) return "Valles de Quito (Cumbayá / Tumbaco)";
    return "Quito, DMQ";
  }
}

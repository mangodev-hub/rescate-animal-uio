import { ValidationError } from "../../../domain/errors";
import { parseLatitude, parseLongitude } from "../../../domain/report";
import type { GeocodingPort, ReverseGeocodeResult } from "../../ports/GeocodingPort";

/** RF04: sector aproximado (barrio/parroquia de Quito) de unas coordenadas. */
export class ResolveSector {
  constructor(private readonly geocoding: GeocodingPort) {}

  execute(input: { lat: unknown; lng: unknown }): Promise<ReverseGeocodeResult> {
    const latitude = parseLatitude(input.lat);
    const longitude = parseLongitude(input.lng);
    if (latitude === null || longitude === null) {
      throw new ValidationError("Latitud y longitud requeridas.");
    }
    return this.geocoding.reverseGeocode(latitude, longitude);
  }
}

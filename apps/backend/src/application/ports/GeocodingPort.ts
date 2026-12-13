export interface ReverseGeocodeResult {
  sector: string;
  displayName: string;
}

export interface GeocodingPort {
  reverseGeocode(latitude: number, longitude: number): Promise<ReverseGeocodeResult>;
}

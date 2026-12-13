import { test } from "node:test";
import assert from "node:assert/strict";
import { cosineSimilarity, haversineMeters } from "./similarity";
import { TRACKING_CODE_PATTERN, generateTrackingCode, normalizeTrackingCode } from "./trackingCode";
import { findDuplicatePairs } from "./duplicates";
import {
  computeMulticriteriaPriority,
  priorityScore,
  statusTransitionError,
  timelineStepFor,
} from "./reportLifecycle";
import { discardError } from "./report";
import { detectImageType } from "./photo";
import { contactDetailsError } from "./user";

test("RF06 · Haversine: ~111 m por milésima de grado de latitud", () => {
  const meters = haversineMeters(-0.2, -78.49, -0.201, -78.49);
  assert.ok(Math.abs(meters - 111.2) < 1, `distancia ${meters}`);
  assert.equal(haversineMeters(-0.2, -78.49, -0.2, -78.49), 0);
});

test("RF06 · similitud del coseno sobre descripciones", () => {
  const same = cosineSimilarity("Perro café herido en la parada", "perro cafe herido junto a la parada de bus");
  const different = cosineSimilarity("Gato negro en el techo", "perro café herido en la parada");
  assert.ok(same !== null && same > 0.6, `similares ${same}`);
  assert.equal(different, 0);
  assert.equal(cosineSimilarity("de la el", "perro"), null);
});

test("RF07 · código de seguimiento alfanumérico de 10 caracteres", () => {
  const codes = new Set(Array.from({ length: 2000 }, () => generateTrackingCode()));
  assert.equal(codes.size, 2000);
  for (const code of codes) assert.match(code, TRACKING_CODE_PATTERN);
  assert.equal(normalizeTrackingCode(" m38g-bqv7w4 "), "M38GBQV7W4");
  assert.equal(normalizeTrackingCode("abc"), null);
  assert.equal(normalizeTrackingCode("' OR 1=1 --"), null);
});

test("RF05/RF08 · prioridad y línea de estados", () => {
  assert.ok(priorityScore("URGENTE", ["ATROPELLADO"]) > priorityScore("NECESITA_AYUDA", ["HERIDO", "ATRAPADO"]));
  assert.ok(priorityScore("ESTABLE", []) > priorityScore(null, []));
  assert.equal(timelineStepFor("RESUELTO"), "RESCATADO");
  assert.equal(timelineStepFor("DESCARTADO"), "CERRADO");
  assert.equal(timelineStepFor("EN_RUTA"), "EN_RUTA");
});

test("RF08 · el caso solo avanza y no se reabre", () => {
  assert.equal(statusTransitionError("REPORTADO", "EN_RUTA"), null);
  assert.equal(statusTransitionError("REPORTADO", "CERRADO"), null);
  assert.equal(statusTransitionError("RESCATADO", "CERRADO"), null);
  assert.equal(statusTransitionError("RESUELTO", "CERRADO"), null);
  assert.ok(statusTransitionError("RESCATADO", "EN_RUTA"));
  assert.ok(statusTransitionError("EN_RUTA", "EN_RUTA"));
  assert.ok(statusTransitionError("CERRADO", "EN_RUTA"));
  assert.ok(statusTransitionError("DESCARTADO", "CERRADO"));
});

test("RF03 · solo se descartan reportes «por verificar» abiertos", () => {
  assert.equal(discardError({ verificationStatus: "POR_VERIFICAR", status: "REPORTADO" }), null);
  assert.ok(discardError({ verificationStatus: "VERIFICADO", status: "REPORTADO" }));
  assert.ok(discardError({ verificationStatus: "DESCARTADO", status: "DESCARTADO" }));
  assert.ok(discardError({ verificationStatus: "POR_VERIFICAR", status: "CERRADO" }));
});

test("RF02 · el tipo de imagen se decide por la firma del archivo", () => {
  assert.equal(detectImageType(new Uint8Array([0xff, 0xd8, 0xff, 0xe1, 0])), "jpg");
  assert.equal(detectImageType(new Uint8Array([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])), "png");
  assert.equal(detectImageType(new TextEncoder().encode("GIF89a")), null);
  assert.equal(detectImageType(new Uint8Array([0, 0, 0, 0x18, 0x66, 0x74, 0x79, 0x70])), null);
});

test("RF01 · datos de contacto obligatorios para rescatistas", () => {
  assert.ok(contactDetailsError("RESCATISTA", "", "Norte"));
  assert.equal(contactDetailsError("FUNDACION", "0991234567", "Norte"), null);
  assert.equal(contactDetailsError("CIUDADANO", undefined, undefined), null);
});

test("HU09 · priorización multicriterio pondera gravedad, antigüedad y cercanía", () => {
  const now = Date.UTC(2026, 11, 12, 12, 0, 0);
  const urgentFar = computeMulticriteriaPriority({
    severity: "URGENTE",
    conditions: ["ATROPELLADO"],
    createdAt: new Date(now - 30 * 60_000),
    latitude: -0.18,
    longitude: -78.48,
    rescuerLat: -0.22,
    rescuerLng: -78.5,
    now,
  });
  const stableNear = computeMulticriteriaPriority({
    severity: "ESTABLE",
    conditions: [],
    createdAt: new Date(now - 30 * 60_000),
    latitude: -0.22,
    longitude: -78.5,
    rescuerLat: -0.22,
    rescuerLng: -78.5,
    now,
  });
  const staleModerate = computeMulticriteriaPriority({
    severity: "NECESITA_AYUDA",
    conditions: ["HERIDO"],
    createdAt: new Date(now - 20 * 3_600_000),
    latitude: -0.22,
    longitude: -78.5,
    rescuerLat: -0.22,
    rescuerLng: -78.5,
    now,
  });

  assert.ok(urgentFar.score > stableNear.score, "urgente vence a estable cercano");
  assert.ok(staleModerate.breakdown.age > 0.8, "el envejecimiento crece con las horas");
  assert.ok(stableNear.distanceMeters !== null && stableNear.distanceMeters < 10);
});

test("HU10 · detección de pares duplicados respeta radio, similitud y descartes", () => {
  const baseTime = new Date(Date.UTC(2026, 11, 12, 10, 0, 0));
  const pairs = findDuplicatePairs(
    [
      {
        id: "r1",
        trackingCode: "AAAA111111",
        description: "perro café herido cerca del parque",
        photoUrl: "/a.jpg",
        sector: "La Carolina",
        severity: "URGENTE",
        status: "REPORTADO",
        createdAt: baseTime,
        latitude: -0.18,
        longitude: -78.48,
        linkedReportsCount: 0,
      },
      {
        id: "r2",
        trackingCode: "BBBB222222",
        description: "perro cafe herido en el parque",
        photoUrl: "/b.jpg",
        sector: "La Carolina",
        severity: "NECESITA_AYUDA",
        status: "REPORTADO",
        createdAt: new Date(baseTime.getTime() + 15 * 60_000),
        latitude: -0.1802,
        longitude: -78.4801,
        linkedReportsCount: 0,
      },
    ],
    { radiusMeters: 300, windowHours: 48, minTextSimilarity: 0.1 },
    new Set(),
  );
  assert.equal(pairs.length, 1);
  assert.equal(pairs[0].timeDiffMinutes, 15);
  assert.ok((pairs[0].textSimilarity ?? 0) > 0.5);

  const dismissed = findDuplicatePairs(
    [
      {
        id: "r1",
        trackingCode: "AAAA111111",
        description: "perro café herido",
        photoUrl: "/a.jpg",
        sector: "La Carolina",
        severity: "URGENTE",
        status: "REPORTADO",
        createdAt: baseTime,
        latitude: -0.18,
        longitude: -78.48,
        linkedReportsCount: 0,
      },
      {
        id: "r2",
        trackingCode: "BBBB222222",
        description: "perro cafe herido",
        photoUrl: "/b.jpg",
        sector: "La Carolina",
        severity: "NECESITA_AYUDA",
        status: "REPORTADO",
        createdAt: new Date(baseTime.getTime() + 10 * 60_000),
        latitude: -0.1801,
        longitude: -78.4801,
        linkedReportsCount: 0,
      },
    ],
    { radiusMeters: 300, windowHours: 48, minTextSimilarity: 0.1 },
    new Set(["r1::r2"]),
  );
  assert.equal(dismissed.length, 0);
});

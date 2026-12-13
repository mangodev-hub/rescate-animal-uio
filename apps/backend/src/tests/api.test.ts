// Pruebas de integración de la API (rutas + middlewares + casos de uso) con
// adaptadores en memoria. Cada bloque cubre los criterios de aceptación de una HU.
// Supabase Auth se simula con FakeSupabaseAuth (tokens emitidos en memoria).
import assert from "node:assert/strict";
import { describe, test } from "node:test";
import request from "supertest";
import type { AccountStatus, Role } from "../domain/user";
import { JPEG, JPEG_NO_ANIMAL, MP4, buildTestApp } from "./support/testApp";

type Ctx = ReturnType<typeof buildTestApp>;

async function createAccount(ctx: Ctx, role: Role, status: AccountStatus = "ACTIVO") {
  return ctx.signIn(role, status);
}

const bearer = (token?: string) => (token ? { Authorization: `Bearer ${token}` } : {});

async function uploadPhoto(ctx: Ctx, content: Buffer = JPEG, token?: string) {
  return request(ctx.app)
    .post("/api/v1/reports/upload-photo")
    .set(bearer(token))
    .attach("photo", content, { filename: "foto.jpg", contentType: "image/jpeg" });
}

async function createReport(ctx: Ctx, body: Record<string, unknown> = {}, token?: string) {
  const photo = await uploadPhoto(ctx, (body.photo as Buffer) ?? JPEG, token);
  const { photo: _photo, ...rest } = body;
  return request(ctx.app)
    .post("/api/v1/reports")
    .set(bearer(token))
    .send({
      photoUrl: photo.body.photoUrl,
      severity: "NECESITA_AYUDA",
      latitude: -0.18,
      longitude: -78.48,
      ...rest,
    });
}

describe("HU01 · Perfil con rol sobre Supabase Auth", () => {
  test("CA01/CA03: /auth/me devuelve el rol y el estado actuales del perfil", async () => {
    const ctx = buildTestApp();
    const citizen = await createAccount(ctx, "CIUDADANO");
    const pending = await createAccount(ctx, "RESCATISTA", "PENDIENTE_VERIFICACION");

    const me = await request(ctx.app).get("/api/v1/auth/me").set(bearer(citizen.token));
    assert.equal(me.status, 200);
    assert.equal(me.body.user.role, "CIUDADANO");
    assert.equal(me.body.user.status, "ACTIVO");
    assert.equal(me.body.user.emailVerified, true);
    assert.equal(me.headers["cache-control"], "no-store");

    const rescuer = await request(ctx.app).get("/api/v1/auth/me").set(bearer(pending.token));
    assert.equal(rescuer.body.user.status, "PENDIENTE_VERIFICACION");
    assert.match(rescuer.body.message, /pendiente/i);
  });

  test("sin token, con token falso o revocado → 401", async () => {
    const ctx = buildTestApp();
    const { token } = await createAccount(ctx, "CIUDADANO");
    assert.equal((await request(ctx.app).get("/api/v1/auth/me")).status, 401);
    assert.equal((await request(ctx.app).get("/api/v1/auth/me").set(bearer("falso"))).status, 401);
    ctx.auth.revoke(token);
    assert.equal((await request(ctx.app).get("/api/v1/auth/me").set(bearer(token))).status, 401);
  });

  test("CA02: primer ingreso social elige rol; rescatista exige teléfono y zona y queda PENDIENTE", async () => {
    const ctx = buildTestApp();
    const google = ctx.signIn("CIUDADANO", "ACTIVO", {
      profileCompleted: false,
      authProvider: "google",
      phone: null,
      coverageZone: null,
    });
    const complete = (body: Record<string, unknown>) =>
      request(ctx.app).post("/api/v1/auth/profile").set(bearer(google.token)).send(body);

    assert.equal((await complete({ role: "RESCATISTA" })).status, 400);
    assert.equal((await complete({ role: "ADMIN" })).status, 400, "nadie se autoasigna ADMIN");

    const ok = await complete({ role: "RESCATISTA", phone: "0991234567", coverageZone: "Sur - Quitumbe" });
    assert.equal(ok.status, 200);
    assert.equal(ok.body.user.role, "RESCATISTA");
    assert.equal(ok.body.user.status, "PENDIENTE_VERIFICACION");
    assert.equal(ok.body.user.profileCompleted, true);

    const again = await complete({ role: "CIUDADANO" });
    assert.equal(again.body.user.role, "RESCATISTA", "el rol no se cambia una vez elegido");
  });

  test("una sesión anónima no puede elegir rol ni entrar a paneles", async () => {
    const ctx = buildTestApp();
    const anon = ctx.signInAnonymously();
    const profile = await request(ctx.app)
      .post("/api/v1/auth/profile")
      .set(bearer(anon.token))
      .send({ role: "RESCATISTA", phone: "0991234567", coverageZone: "Norte" });
    assert.equal(profile.status, 403);
    assert.equal((await request(ctx.app).get("/api/v1/rescuer/reports").set(bearer(anon.token))).status, 403);
    assert.equal((await request(ctx.app).get("/api/v1/admin/accounts").set(bearer(anon.token))).status, 403);
  });

  test("DELETE /auth/me elimina la cuenta registrada, anonimiza reportes y rechaza anónimos o sin token", async () => {
    const ctx = buildTestApp();
    assert.equal((await request(ctx.app).delete("/api/v1/auth/me")).status, 401);

    const anon = ctx.signInAnonymously();
    assert.equal((await request(ctx.app).delete("/api/v1/auth/me").set(bearer(anon.token))).status, 403);

    const citizen = await createAccount(ctx, "CIUDADANO");
    const created = await createReport(ctx, { severity: "URGENTE" }, citizen.token);
    assert.equal(created.status, 201);

    const del = await request(ctx.app).delete("/api/v1/auth/me").set(bearer(citizen.token));
    assert.equal(del.status, 200);
    assert.match(del.body.message, /eliminada/i);

    assert.equal((await request(ctx.app).get("/api/v1/auth/me").set(bearer(citizen.token))).status, 401);
    const track = await request(ctx.app).get(`/api/v1/reports/track/${created.body.trackingCode}`);
    assert.equal(track.status, 200);
    assert.equal(ctx.reports.reports.find((r) => r.id === created.body.report.id)?.userId, null);
  });

  test("CA04: rescatista pendiente o ciudadano reciben 403 en el panel; sin token, 401", async () => {
    const ctx = buildTestApp();
    const pending = await createAccount(ctx, "RESCATISTA", "PENDIENTE_VERIFICACION");
    const citizen = await createAccount(ctx, "CIUDADANO");
    for (const token of [pending.token, citizen.token]) {
      const list = await request(ctx.app).get("/api/v1/rescuer/reports").set(bearer(token));
      assert.equal(list.status, 403);
      const discard = await request(ctx.app).patch("/api/v1/rescuer/reports/x/discard").set(bearer(token));
      assert.equal(discard.status, 403);
    }
    assert.equal((await request(ctx.app).get("/api/v1/rescuer/reports")).status, 401);
  });

  test("CA06: solo el ADMIN verifica; la verificación y su retiro aplican sin volver a iniciar sesión", async () => {
    const ctx = buildTestApp();
    const admin = await createAccount(ctx, "ADMIN");
    const rescuer = await createAccount(ctx, "RESCATISTA", "PENDIENTE_VERIFICACION");
    const asRescuer = () => request(ctx.app).get("/api/v1/rescuer/reports").set(bearer(rescuer.token));

    const notAdmin = await request(ctx.app).get("/api/v1/admin/accounts").set(bearer(rescuer.token));
    assert.equal(notAdmin.status, 403);

    const setStatus = (status: string) =>
      request(ctx.app)
        .patch(`/api/v1/admin/accounts/${rescuer.user.id}/status`)
        .set(bearer(admin.token))
        .send({ status });

    assert.equal((await setStatus("ACTIVO")).status, 200);
    assert.equal((await asRescuer()).status, 200, "el JWT vigente ya da acceso");
    assert.equal((await setStatus("PENDIENTE_VERIFICACION")).status, 200);
    assert.equal((await asRescuer()).status, 403, "retirar la verificación corta el acceso al instante");
  });
});

describe("HU02 · Sesión anónima de Supabase", () => {
  test("el reporte anónimo aparece en «Mis casos» de la sesión y pasa a la cuenta al iniciar sesión", async () => {
    const ctx = buildTestApp();
    const anon = ctx.signInAnonymously();
    const created = await createReport(ctx, {}, anon.token);
    assert.equal(created.status, 201);
    assert.equal(created.body.report.userId, anon.user.id);

    const mineAnon = await request(ctx.app).get("/api/v1/user/reports").set(bearer(anon.token));
    assert.equal(mineAnon.body.reports.length, 1);

    const citizen = await createAccount(ctx, "CIUDADANO");
    const claim = await request(ctx.app)
      .post("/api/v1/user/claim-anonymous-reports")
      .set(bearer(citizen.token))
      .send({ anonymousToken: anon.token });
    assert.equal(claim.status, 200);
    assert.equal(claim.body.claimed, 1);

    const mine = await request(ctx.app).get("/api/v1/user/reports").set(bearer(citizen.token));
    assert.equal(mine.body.reports.length, 1);
  });

  test("solo se vinculan sesiones anónimas válidas", async () => {
    const ctx = buildTestApp();
    const citizen = await createAccount(ctx, "CIUDADANO");
    const other = await createAccount(ctx, "CIUDADANO");
    const claim = (anonymousToken: string) =>
      request(ctx.app)
        .post("/api/v1/user/claim-anonymous-reports")
        .set(bearer(citizen.token))
        .send({ anonymousToken });
    assert.equal((await claim(other.token)).status, 400, "no se roban reportes de otra cuenta");
    assert.equal((await claim("token-inventado")).status, 400);
  });
});

describe("Control de peticiones repetidas (fotos y envío)", () => {
  test("doble envío del mismo reporte: un solo reporte y el mismo código", async () => {
    const ctx = buildTestApp();
    const photo = await uploadPhoto(ctx);
    const send = () =>
      request(ctx.app).post("/api/v1/reports").send({ photoUrl: photo.body.photoUrl, severity: "URGENTE" });

    const first = await send();
    const second = await send();
    assert.equal(first.status, 201);
    assert.equal(second.status, 200);
    assert.equal(second.body.alreadySubmitted, true);
    assert.equal(second.body.trackingCode, first.body.trackingCode);
    assert.equal(ctx.reports.reports.length, 1);
  });

  test("dos envíos simultáneos (doble toque) crean un solo reporte", async () => {
    const ctx = buildTestApp();
    const photo = await uploadPhoto(ctx);
    const body = { photoUrl: photo.body.photoUrl, severity: "ESTABLE" };
    const results = await Promise.all([
      request(ctx.app).post("/api/v1/reports").send(body),
      request(ctx.app).post("/api/v1/reports").send(body),
    ]);
    const statuses = results.map((r) => r.status).sort();
    assert.equal(statuses.filter((s) => s === 201).length, 1, `estados ${statuses}`);
    assert.ok(statuses.every((s) => [200, 201, 409].includes(s)), `estados ${statuses}`);
    assert.equal(ctx.reports.reports.length, 1);
  });

  test("límite de fotos pendientes por persona; enviar un reporte libera cupo", async () => {
    const ctx = buildTestApp({ uploadPolicy: { ttlMinutes: 120, maxPendingPerHour: 2 } });
    const anon = ctx.signInAnonymously();
    const first = await uploadPhoto(ctx, JPEG, anon.token);
    await uploadPhoto(ctx, JPEG, anon.token);
    const third = await uploadPhoto(ctx, JPEG, anon.token);
    assert.equal(third.status, 429);
    assert.match(third.body.error, /muchas fotos/);

    const other = ctx.signInAnonymously();
    assert.equal((await uploadPhoto(ctx, JPEG, other.token)).status, 200, "el límite es por persona");

    await request(ctx.app)
      .post("/api/v1/reports")
      .set(bearer(anon.token))
      .send({ photoUrl: first.body.photoUrl, severity: "ESTABLE" });
    assert.equal((await uploadPhoto(ctx, JPEG, anon.token)).status, 200);
  });

  test("una foto subida desde otra sesión no se puede usar", async () => {
    const ctx = buildTestApp();
    const owner = ctx.signInAnonymously();
    const intruder = ctx.signInAnonymously();
    const photo = await uploadPhoto(ctx, JPEG, owner.token);
    const res = await request(ctx.app)
      .post("/api/v1/reports")
      .set(bearer(intruder.token))
      .send({ photoUrl: photo.body.photoUrl, severity: "ESTABLE" });
    assert.equal(res.status, 403);
  });

  test("las fotos que nunca se usan expiran y se borran del almacenamiento", async () => {
    let now = new Date("2026-11-16T12:00:00Z");
    const ctx = buildTestApp({ now: () => now, uploadPolicy: { ttlMinutes: 30, maxPendingPerHour: 10 } });
    const unused = await uploadPhoto(ctx);
    const used = await uploadPhoto(ctx);
    await request(ctx.app).post("/api/v1/reports").send({ photoUrl: used.body.photoUrl, severity: "ESTABLE" });

    now = new Date("2026-11-16T12:31:00Z");
    const late = await request(ctx.app)
      .post("/api/v1/reports")
      .send({ photoUrl: unused.body.photoUrl, severity: "ESTABLE" });
    assert.equal(late.status, 400);

    const { removed } = await ctx.cleanup.execute();
    assert.equal(removed, 1);
    assert.equal(ctx.storage.files.size, 1, "la foto del reporte se conserva");
  });
});

describe("HU02/HU03 · Reporte con foto y validación con IA", () => {
  test("HU02 CA01: reporte anónimo → 201 con código", async () => {
    const ctx = buildTestApp();
    const res = await createReport(ctx);
    assert.equal(res.status, 201);
    assert.match(res.body.trackingCode, /^[A-Z0-9]{8,10}$/);
    assert.equal(res.body.report.userId, null);
  });

  test("HU02 CA02: un video con Content-Type de imagen se rechaza por su contenido", async () => {
    const ctx = buildTestApp();
    const res = await uploadPhoto(ctx, MP4);
    assert.equal(res.status, 400);
    assert.match(res.body.error, /JPEG y PNG/);
    const wrongMime = await request(ctx.app)
      .post("/api/v1/reports/upload-photo")
      .attach("photo", JPEG, { filename: "v.mp4", contentType: "video/mp4" });
    assert.equal(wrongMime.status, 400);
  });

  test("HU02 CA04: con sesión, el reporte aparece en «Mis casos»", async () => {
    const ctx = buildTestApp();
    const citizen = await createAccount(ctx, "CIUDADANO");
    await createReport(ctx, {}, citizen.token);
    const mine = await request(ctx.app)
      .get("/api/v1/user/reports")
      .set("Authorization", `Bearer ${citizen.token}`);
    assert.equal(mine.body.reports.length, 1);
  });

  test("HU03 CA01–CA04: advertencia, POR_VERIFICAR, filtro y descarte", async () => {
    const ctx = buildTestApp();
    const ok = await uploadPhoto(ctx, JPEG);
    assert.equal(ok.body.isAnimalDetected, true);
    assert.equal(ok.body.warning, null);

    const doubtful = await uploadPhoto(ctx, JPEG_NO_ANIMAL);
    assert.equal(doubtful.body.isAnimalDetected, false);
    assert.ok(doubtful.body.warning);

    const created = await request(ctx.app).post("/api/v1/reports").send({
      photoUrl: doubtful.body.photoUrl,
      continuedAnyway: true,
      severity: "ESTABLE",
    });
    assert.equal(created.body.report.verificationStatus, "POR_VERIFICAR");

    const rescuer = await createAccount(ctx, "RESCATISTA");
    const auth = { Authorization: `Bearer ${rescuer.token}` };
    const filtered = await request(ctx.app).get("/api/v1/rescuer/reports?filter=POR_VERIFICAR").set(auth);
    assert.deepEqual(
      filtered.body.reports.map((r: { id: string }) => r.id),
      [created.body.report.id],
    );

    const discard = await request(ctx.app)
      .patch(`/api/v1/rescuer/reports/${created.body.report.id}/discard`)
      .set(auth);
    assert.equal(discard.status, 200);
    assert.equal(discard.body.report.verificationStatus, "DESCARTADO");
    assert.equal(discard.body.report.discardReason, "no es un animal");
  });

  test("HU03: solo se descartan reportes «por verificar», una sola vez; inexistente → 404", async () => {
    const ctx = buildTestApp();
    const rescuer = await createAccount(ctx, "RESCATISTA");
    const auth = { Authorization: `Bearer ${rescuer.token}` };
    const verified = await createReport(ctx);
    const res = await request(ctx.app)
      .patch(`/api/v1/rescuer/reports/${verified.body.report.id}/discard`)
      .set(auth);
    assert.equal(res.status, 409);

    const missing = await request(ctx.app).patch("/api/v1/rescuer/reports/no-existe/discard").set(auth);
    assert.equal(missing.status, 404);
    assert.doesNotMatch(missing.body.error, /prisma|stack|Error:/i);
  });
});

describe("HU04/HU05 · Ubicación y gravedad", () => {
  test("HU04 CA04: guarda coordenadas y resuelve el sector si no llega", async () => {
    const ctx = buildTestApp();
    const res = await createReport(ctx, { latitude: -0.1807, longitude: -78.4678 });
    assert.equal(res.body.report.latitude, -0.1807);
    assert.equal(res.body.report.sector, "Iñaquito, Quito");
  });

  test("HU05 CA01–CA03: gravedad obligatoria, condiciones válidas y persistidas", async () => {
    const ctx = buildTestApp();
    assert.equal((await createReport(ctx, { severity: undefined })).status, 400);
    assert.equal((await createReport(ctx, { conditions: ["VOLANDO"] })).status, 400);
    const ok = await createReport(ctx, { severity: "URGENTE", conditions: ["HERIDO", "ATRAPADO"] });
    assert.equal(ok.body.report.severity, "URGENTE");
    assert.deepEqual(ok.body.report.conditions, ["HERIDO", "ATRAPADO"]);
  });
});

describe("HU06/HU07 · Duplicados y código de seguimiento", () => {
  test("HU06: detecta el caso cercano y «Sí, es el mismo» lo asocia sin duplicar la alerta", async () => {
    const ctx = buildTestApp();
    const first = await createReport(ctx, { description: "perro café herido en la parada", severity: "ESTABLE" });
    const check = await request(ctx.app)
      .post("/api/v1/reports/check-duplicates")
      .send({ latitude: -0.1801, longitude: -78.4801, description: "perro café herido" });
    assert.equal(check.body.candidates.length, 1);
    assert.ok(check.body.candidates[0].distanceMeters < 300);
    assert.equal(
      check.body.candidates[0].trackingCode,
      undefined,
      "no expone el código de seguimiento de otros reportes",
    );

    const linked = await createReport(ctx, {
      parentReportId: first.body.report.id,
      severity: "URGENTE",
    });
    assert.equal(linked.body.linkedToTrackingCode, first.body.trackingCode);
    const parent = ctx.reports.reports.find((r) => r.id === first.body.report.id)!;
    assert.equal(parent.linkedReportsCount, 1);
    assert.equal(parent.severity, "URGENTE", "el caso hereda la gravedad más alta");

    const rescuer = await createAccount(ctx, "RESCATISTA");
    const inbox = await request(ctx.app)
      .get("/api/v1/rescuer/reports")
      .set("Authorization", `Bearer ${rescuer.token}`);
    assert.equal(inbox.body.reports.length, 1, "el reporte unido no crea otra alerta");
  });

  test("HU06: no asocia reportes a un caso cerrado o descartado y conserva la foto para reenviar", async () => {
    const ctx = buildTestApp();
    const rescuer = await createAccount(ctx, "RESCATISTA");
    const auth = { Authorization: `Bearer ${rescuer.token}` };

    const closed = await createReport(ctx, { severity: "ESTABLE" });
    await request(ctx.app)
      .patch(`/api/v1/rescuer/reports/${closed.body.report.id}/status`)
      .set(auth)
      .send({ status: "CERRADO" });

    const photo = await uploadPhoto(ctx);
    const attempt = await request(ctx.app).post("/api/v1/reports").send({
      photoUrl: photo.body.photoUrl,
      severity: "URGENTE",
      parentReportId: closed.body.report.id,
    });
    assert.equal(attempt.status, 409);

    // La foto no se consumió en el intento rechazado y puede enviarse como caso nuevo.
    const retry = await request(ctx.app).post("/api/v1/reports").send({
      photoUrl: photo.body.photoUrl,
      severity: "URGENTE",
    });
    assert.equal(retry.status, 201);

    const doubtful = await uploadPhoto(ctx, JPEG_NO_ANIMAL);
    const pendingDiscard = await request(ctx.app).post("/api/v1/reports").send({
      photoUrl: doubtful.body.photoUrl,
      continuedAnyway: true,
      severity: "ESTABLE",
    });
    await request(ctx.app)
      .patch(`/api/v1/rescuer/reports/${pendingDiscard.body.report.id}/discard`)
      .set(auth);

    const photo2 = await uploadPhoto(ctx);
    const attemptDiscarded = await request(ctx.app).post("/api/v1/reports").send({
      photoUrl: photo2.body.photoUrl,
      severity: "ESTABLE",
      parentReportId: pendingDiscard.body.report.id,
    });
    assert.equal(attemptDiscarded.status, 409);
  });

  test("HU07 CA01: códigos únicos de 8 a 10 caracteres", async () => {
    const ctx = buildTestApp();
    const codes = new Set<string>();
    for (let i = 0; i < 5; i++) codes.add((await createReport(ctx)).body.trackingCode);
    assert.equal(codes.size, 5);
  });
});

describe("HU08 · Consulta del estado por código", () => {
  test("CA01/CA03: línea de estados, nota y ubicación reflejan al instante al rescatista", async () => {
    const ctx = buildTestApp();
    const created = await createReport(ctx);
    const rescuer = await createAccount(ctx, "FUNDACION");
    await request(ctx.app)
      .patch(`/api/v1/rescuer/reports/${created.body.report.id}/status`)
      .set("Authorization", `Bearer ${rescuer.token}`)
      .send({ status: "EN_RUTA", note: "Voy en camino, llego en 15 min" });

    const track = await request(ctx.app).get(`/api/v1/reports/track/${created.body.trackingCode.toLowerCase()}`);
    assert.equal(track.status, 200);
    assert.equal(track.headers["cache-control"], "no-store");
    assert.equal(track.body.currentStep, "EN_RUTA");
    assert.equal(track.body.lastNote.note, "Voy en camino, llego en 15 min");
    assert.equal(track.body.location.latitude, -0.18);
    assert.equal(track.body.userId, undefined, "no expone datos del ciudadano");
  });

  test("CA02: código inexistente o malicioso → 404 con mensaje claro", async () => {
    const ctx = buildTestApp();
    for (const code of ["ZZZZZZZZZZ", "abc", "' OR 1=1 --"]) {
      const res = await request(ctx.app).get(`/api/v1/reports/track/${encodeURIComponent(code)}`);
      assert.equal(res.status, 404);
      assert.deepEqual(Object.keys(res.body), ["error"]);
    }
  });

  test("el caso solo avanza: no retrocede, no se reabre y los reportes unidos van por el principal", async () => {
    const ctx = buildTestApp();
    const rescuer = await createAccount(ctx, "RESCATISTA");
    const auth = { Authorization: `Bearer ${rescuer.token}` };
    const created = await createReport(ctx);
    const id = created.body.report.id;
    const move = (status: string, reportId = id) =>
      request(ctx.app).patch(`/api/v1/rescuer/reports/${reportId}/status`).set(auth).send({ status });

    assert.equal((await move("RESCATADO")).status, 200, "puede saltar pasos");
    assert.equal((await move("EN_RUTA")).status, 409, "no retrocede");
    assert.equal((await move("CERRADO")).status, 200, "«Rescatado» se puede cerrar");
    assert.equal((await move("EN_RUTA")).status, 409, "un caso cerrado no se reabre");
    assert.equal((await move("REPORTADO")).status, 400);

    const other = await createReport(ctx);
    const child = await createReport(ctx, { parentReportId: other.body.report.id });
    assert.equal((await move("EN_RUTA", child.body.report.id)).status, 409);
  });
});

describe("Seguridad · cabeceras HTTP", () => {
  test("toda respuesta de la API lleva cabeceras de seguridad y no revela Express", async () => {
    const ctx = buildTestApp();
    const res = await request(ctx.app).get("/api/v1/health");
    assert.equal(res.status, 200);
    assert.equal(res.headers["x-content-type-options"], "nosniff");
    assert.equal(res.headers["x-frame-options"], "DENY");
    assert.equal(res.headers["referrer-policy"], "no-referrer");
    assert.match(res.headers["content-security-policy"], /default-src 'none'/);
    assert.match(res.headers["content-security-policy"], /frame-ancestors 'none'/);
    assert.equal(res.headers["x-powered-by"], undefined);
    // HSTS solo en producción (detrás de HTTPS).
    assert.equal(res.headers["strict-transport-security"], undefined);
  });

  test("las rutas inexistentes también responden con cabeceras de seguridad", async () => {
    const ctx = buildTestApp();
    const res = await request(ctx.app).get("/api/v1/no-existe");
    assert.equal(res.status, 404);
    assert.equal(res.headers["x-content-type-options"], "nosniff");
  });
});

describe("HU09–HU13 · Panel operativo, duplicados, asignación y administración", () => {
  test("HU11: rescatista se asigna un caso, guarda nota inmutable y se refleja en tracking; pendiente recibe 403", async () => {
    const ctx = buildTestApp();
    const rescuer = await createAccount(ctx, "RESCATISTA");
    const pending = await createAccount(ctx, "RESCATISTA", "PENDIENTE_VERIFICACION");
    const created = await createReport(ctx, { severity: "URGENTE" });

    assert.equal(
      (await request(ctx.app).patch(`/api/v1/rescuer/reports/${created.body.report.id}/assign`).set(bearer(pending.token))).status,
      403,
    );

    const assigned = await request(ctx.app)
      .patch(`/api/v1/rescuer/reports/${created.body.report.id}/assign`)
      .set(bearer(rescuer.token));
    assert.equal(assigned.status, 200);
    assert.equal(assigned.body.report.assignedToId, rescuer.user.id);

    const mine = await request(ctx.app)
      .get("/api/v1/rescuer/reports?filter=ASIGNADOS")
      .set(bearer(rescuer.token));
    assert.equal(mine.status, 200);
    assert.equal(mine.body.reports.length, 1);

    const noteRes = await request(ctx.app)
      .post(`/api/v1/rescuer/reports/${created.body.report.id}/notes`)
      .set(bearer(rescuer.token))
      .send({ note: "Brigada confirmada en coordinación" });
    assert.equal(noteRes.status, 201);

    const track = await request(ctx.app).get(`/api/v1/reports/track/${created.body.trackingCode}`);
    assert.equal(track.body.lastNote.note, "Brigada confirmada en coordinación");
  });

  test("HU10: detecta pares duplicados, permite «Unir reportes» o «Son distintos»", async () => {
    const ctx = buildTestApp();
    const rescuer = await createAccount(ctx, "FUNDACION");
    const auth = bearer(rescuer.token);

    const r1 = await createReport(ctx, {
      description: "perro café atropellado en la parada",
      severity: "ESTABLE",
      latitude: -0.18,
      longitude: -78.48,
    });
    const r2 = await createReport(ctx, {
      description: "perro cafe atropellado junto a la parada",
      severity: "URGENTE",
      latitude: -0.1801,
      longitude: -78.4801,
    });
    const r3 = await createReport(ctx, {
      description: "perro café atropellado en parada sur",
      severity: "NECESITA_AYUDA",
      latitude: -0.1802,
      longitude: -78.4802,
    });

    const list1 = await request(ctx.app).get("/api/v1/rescuer/duplicates").set(auth);
    assert.equal(list1.status, 200);
    assert.ok(list1.body.pairs.length >= 1);

    const dismiss = await request(ctx.app)
      .post("/api/v1/rescuer/duplicates/dismiss")
      .set(auth)
      .send({ reportAId: r1.body.report.id, reportBId: r3.body.report.id });
    assert.equal(dismiss.status, 200);

    const merge = await request(ctx.app)
      .post("/api/v1/rescuer/duplicates/merge")
      .set(auth)
      .send({ duplicateId: r2.body.report.id, targetId: r1.body.report.id });
    assert.equal(merge.status, 200);
    assert.equal(merge.body.report.linkedReportsCount, 1);
    assert.equal(merge.body.report.severity, "URGENTE");
  });

  test("HU12/HU13: admin consulta métricas, actualiza umbrales, edita roles y rechaza no-admin con 403", async () => {
    const ctx = buildTestApp();
    const admin = await createAccount(ctx, "ADMIN");
    const citizen = await createAccount(ctx, "CIUDADANO");

    assert.equal((await request(ctx.app).get("/api/v1/admin/metrics").set(bearer(citizen.token))).status, 403);
    assert.equal(
      (await request(ctx.app).patch("/api/v1/admin/config").set(bearer(citizen.token)).send({ duplicateRadiusMeters: 500 })).status,
      403,
    );

    await createReport(ctx, { severity: "URGENTE", sector: "Iñaquito" });

    const metrics = await request(ctx.app).get("/api/v1/admin/metrics").set(bearer(admin.token));
    assert.equal(metrics.status, 200);
    assert.equal(metrics.body.metrics.openCriticalAlerts, 1);

    const patchCfg = await request(ctx.app)
      .patch("/api/v1/admin/config")
      .set(bearer(admin.token))
      .send({
        duplicateRadiusMeters: 600,
        duplicateWindowMinutes: 1440,
        duplicateMinTextSimilarity: 0.25,
        weightSeverity: 60,
        weightAge: 20,
        weightDistance: 20,
      });
    assert.equal(patchCfg.status, 200);
    assert.equal(patchCfg.body.config.duplicateRadiusMeters, 600);
    assert.equal(patchCfg.body.config.weightSeverity, 0.6);

    const dupCheck = await request(ctx.app)
      .post("/api/v1/reports/check-duplicates")
      .send({ latitude: -0.18, longitude: -78.48, description: "perro" });
    assert.equal(dupCheck.body.radiusMeters, 600);

    const roleUpdate = await request(ctx.app)
      .patch(`/api/v1/admin/accounts/${citizen.user.id}/role`)
      .set(bearer(admin.token))
      .send({ role: "RESCATISTA" });
    assert.equal(roleUpdate.status, 200);
    assert.equal(roleUpdate.body.account.role, "RESCATISTA");

    const selfDemote = await request(ctx.app)
      .patch(`/api/v1/admin/accounts/${admin.user.id}/role`)
      .set(bearer(admin.token))
      .send({ role: "CIUDADANO" });
    assert.equal(selfDemote.status, 409);
  });
});

import express, { Request, Response } from "express";
import cors from "cors";
import bcrypt from "bcrypt";
import jwt from "jsonwebtoken";
import multer from "multer";
import path from "path";
import fs from "fs";
import {
  PrismaClient,
  Role,
  AccountStatus,
  VerificationStatus,
} from "@prisma/client";
import { SmartVisionAdapter } from "./adapters/SmartVisionAdapter";
import {
  authenticateJWT,
  requireVerifiedRescuer,
  AuthRequest,
} from "./middlewares/auth.middleware";
import { config } from "./config";

const app = express();
const prisma = new PrismaClient();
const visionService = new SmartVisionAdapter();

app.use(
  cors({
    origin: (origin, callback) => {
      if (!origin || config.corsOrigins.includes(origin)) {
        callback(null, true);
      } else {
        callback(null, false);
      }
    },
  }),
);
app.use(express.json());

const uploadsDir = path.join(process.cwd(), "uploads");
if (!fs.existsSync(uploadsDir)) {
  fs.mkdirSync(uploadsDir, { recursive: true });
}
app.use("/uploads", express.static(uploadsDir));

interface StoredDetection {
  hasAnimal: boolean;
  confidence: number;
  label: string;
  expiresAt: number;
}

const DETECTION_CACHE_TTL_MS = 30 * 60 * 1000;
const detectionCache = new Map<string, StoredDetection>();

function rememberDetection(photoUrl: string, detection: Omit<StoredDetection, "expiresAt">): void {
  const now = Date.now();
  for (const [key, entry] of detectionCache) {
    if (entry.expiresAt <= now) detectionCache.delete(key);
  }
  detectionCache.set(photoUrl, { ...detection, expiresAt: now + DETECTION_CACHE_TTL_MS });
}

function getStoredDetection(photoUrl: string): Omit<StoredDetection, "expiresAt"> | null {
  const entry = detectionCache.get(photoUrl);
  if (!entry) return null;
  if (entry.expiresAt <= Date.now()) {
    detectionCache.delete(photoUrl);
    return null;
  }
  const { expiresAt: _expiresAt, ...detection } = entry;
  return detection;
}

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 8 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const allowedTypes = ["image/jpeg", "image/png", "image/jpg"];
    if (allowedTypes.includes(file.mimetype)) {
      cb(null, true);
    } else {
      cb(
        new Error(
          "Tipo de archivo no permitido. Solo se permiten imágenes JPEG y PNG.",
        ),
      );
    }
  },
});

app.post("/api/v1/auth/register", async (req: Request, res: Response) => {
  try {
    const { email, password, name, role, phone, coverageZone } = req.body;

    if (!email || !password || !name || !role) {
      return res
        .status(400)
        .json({ error: "Nombre, correo, contraseña y rol son obligatorios." });
    }

    const validRoles: Role[] = ["CIUDADANO", "RESCATISTA", "FUNDACION"];
    if (!validRoles.includes(role)) {
      return res.status(400).json({ error: "Rol inválido." });
    }

    if (
      (role === "RESCATISTA" || role === "FUNDACION") &&
      (!phone || !coverageZone)
    ) {
      return res.status(400).json({
        error:
          "Para rescatistas y fundaciones, se requiere un número de teléfono y un área de cobertura.",
      });
    }

    const passwordHash = await bcrypt.hash(password, 10);
    const initialStatus: AccountStatus =
      role === "CIUDADANO" ? "ACTIVO" : "PENDIENTE_VERIFICACION";

    const user = await prisma.user.create({
      data: {
        email,
        passwordHash,
        name,
        role,
        status: initialStatus,
        phone: phone || null,
        coverageZone: coverageZone || null,
      },
    });

    const token = jwt.sign(
      { sub: user.id, email: user.email, role: user.role, status: user.status },
      config.jwtSecret,
      { expiresIn: "24h" },
    );

    return res.status(201).json({
      message:
        initialStatus === "PENDIENTE_VERIFICACION"
          ? "Cuenta registrada en estado pendiente hasta su verificación."
          : "Cuenta registrada y activada exitosamente.",
      token,
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        role: user.role,
        status: user.status,
        coverageZone: user.coverageZone,
      },
    });
  } catch (error: any) {
    if (error?.code === "P2002") {
      return res.status(409).json({ error: "El correo ya está registrado." });
    }
    return res.status(500).json({ error: "Error interno del servidor." });
  }
});

app.post("/api/v1/auth/login", async (req: Request, res: Response) => {
  try {
    const { email, password, rememberMe = false } = req.body;

    if (!email || !password) {
      return res
        .status(400)
        .json({ error: "Correo y contraseña son obligatorios." });
    }

    const user = await prisma.user.findUnique({ where: { email } });
    if (!user?.passwordHash) {
      return res.status(401).json({ error: "Correo o contraseña incorrectos." });
    }

    const passwordMatches = await bcrypt.compare(password, user.passwordHash);
    if (!passwordMatches) {
      return res.status(401).json({ error: "Correo o contraseña incorrectos." });
    }

    await prisma.user.update({
      where: { id: user.id },
      data: { rememberMe: Boolean(rememberMe) },
    });

    const token = jwt.sign(
      { sub: user.id, email: user.email, role: user.role, status: user.status },
      config.jwtSecret,
      { expiresIn: rememberMe ? "30d" : "24h" },
    );

    return res.json({
      message:
        user.status === "PENDIENTE_VERIFICACION"
          ? "Sesión iniciada. Tu cuenta está pendiente de verificación."
          : "Sesión iniciada correctamente.",
      token,
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        role: user.role,
        status: user.status,
        coverageZone: user.coverageZone,
      },
    });
  } catch (error: any) {
    return res.status(500).json({ error: "Error interno del servidor." });
  }
});

app.post("/api/v1/auth/social", async (req: Request, res: Response) => {
  try {
    const { provider, email, name, role = "CIUDADANO" } = req.body;
    const allowedProviders = ["GOOGLE", "FACEBOOK"];
    if (!allowedProviders.includes(provider)) {
      return res.status(400).json({ error: "Proveedor no válido." });
    }

    let user = await prisma.user.findUnique({ where: { email } });
    if (!user) {
      user = await prisma.user.create({
        data: {
          email,
          name: name || email.split("@")[0],
          role,
          status: role === "CIUDADANO" ? "ACTIVO" : "PENDIENTE_VERIFICACION",
          authProvider: provider,
        },
      });
    }

    const token = jwt.sign(
      { sub: user.id, email: user.email, role: user.role, status: user.status },
      config.jwtSecret,
      { expiresIn: "7d" },
    );

    return res.json({
      token,
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        role: user.role,
        status: user.status,
        authProvider: user.authProvider,
      },
    });
  } catch (error: any) {
    return res.status(500).json({ error: error.message });
  }
});

app.post(
  "/api/v1/auth/forgot-password",
  async (req: Request, res: Response) => {
    const { email } = req.body;
    return res.json({
      message: `Se han enviado las instrucciones de recuperación a ${email}.`,
    });
  },
);


app.post("/api/v1/reports/upload-photo", (req: Request, res: Response) => {
  upload.single("photo")(req, res, async (err: any) => {
    if (err) {
      return res.status(400).json({ error: err.message });
    }
    if (!req.file) {
      return res
        .status(400)
        .json({ error: "Debe adjuntar una foto en formato JPG o PNG." });
    }

    try {
      const ext = req.file.mimetype === "image/png" ? ".png" : ".jpg";
      const savedFileName = `report-${Date.now()}${ext}`;
      const savedPath = path.join(uploadsDir, savedFileName);
      fs.writeFileSync(savedPath, req.file.buffer);

      // Validación de presencia de animal con CLIP (HU03)
      const detection = await visionService.detectAnimal(
        req.file.buffer,
        req.file.originalname,
        req.file.mimetype,
      );

      // Ruta relativa para que funcione tanto en localhost como detrás de un túnel.
      const photoUrl = `/uploads/${savedFileName}`;

      // El resultado de la IA se guarda en el servidor; el cliente no puede manipularlo.
      rememberDetection(photoUrl, {
        hasAnimal: detection.hasAnimal,
        confidence: detection.confidence,
        label: detection.label,
      });

      return res.status(200).json({
        photoUrl,
        isAnimalDetected: detection.hasAnimal,
        confidence: detection.confidence,
        detectedLabel: detection.label,
        warning:
          detection.label === "no_se_pudo_analizar"
            ? "No se pudo analizar la foto. Puedes cambiarla o continuar de todos modos para que un rescatista la revise."
            : !detection.hasAnimal
              ? "La foto no parece mostrar un animal. ¿Deseas cambiar la foto o continuar de todos modos?"
              : null,
      });
    } catch (error: any) {
      return res.status(500).json({ error: "No se pudo analizar la imagen." });
    }
  });
});

app.post("/api/v1/reports", async (req: Request, res: Response) => {
  try {
    const { photoUrl, continuedAnyway, description } = req.body;

    if (!photoUrl || typeof photoUrl !== "string") {
      return res.status(400).json({ error: "La fotografía es obligatoria." });
    }

    const detection = getStoredDetection(photoUrl);
    if (!detection) {
      return res.status(400).json({
        error:
          "La foto no es válida o expiró. Vuelve a adjuntarla desde el reporte.",
      });
    }

    // El estado de verificación lo decide el servidor con su propia detección IA (HU03).
    const verificationStatus: VerificationStatus =
      detection.hasAnimal && continuedAnyway !== true
        ? "VERIFICADO"
        : "POR_VERIFICAR";

    const report = await prisma.report.create({
      data: {
        photoUrl,
        isAnimalDetected: detection.hasAnimal,
        confidenceScore: Number(detection.confidence ?? 1.0),
        detectedLabel: detection.label || "animal",
        verificationStatus,
        description: description || "Reporte rápido sin cuenta",
        status: "REPORTADO",
      },
    });

    return res.status(201).json({
      message:
        verificationStatus === "POR_VERIFICAR"
          ? "Reporte guardado con la marca «por verificar» para revisión de un rescatista."
          : "Reporte enviado exitosamente.",
      report,
    });
  } catch (error: any) {
    return res.status(500).json({ error: "No se pudo registrar el reporte." });
  }
});

app.get(
  "/api/v1/rescuer/reports",
  authenticateJWT,
  requireVerifiedRescuer,
  async (req: AuthRequest, res: Response) => {
    const { filter } = req.query;
    const whereClause =
      filter === "POR_VERIFICAR"
        ? { verificationStatus: "POR_VERIFICAR" as VerificationStatus }
        : {};

    const reports = await prisma.report.findMany({
      where: whereClause,
      orderBy: { createdAt: "desc" },
    });

    return res.json({ reports });
  },
);

app.patch(
  "/api/v1/rescuer/reports/:id/discard",
  authenticateJWT,
  requireVerifiedRescuer,
  async (req: AuthRequest, res: Response) => {
    try {
      const id = String(req.params.id);
      const { reason } = req.body;

      const updated = await prisma.report.update({
        where: { id },
        data: {
          verificationStatus: "DESCARTADO",
          status: "DESCARTADO",
          discardReason: reason || "no es un animal",
        },
      });

      return res.json({
        message: "Reporte descartado con el motivo «no es un animal».",
        report: updated,
      });
    } catch (error: any) {
      return res.status(500).json({ error: error.message });
    }
  },
);

const PORT = config.port;
app.listen(PORT, () => {
  console.log(
    ` Servidor Backend Rescate Animal Quito corriendo en http://localhost:${PORT}`,
  );
  SmartVisionAdapter.warmUp();
});

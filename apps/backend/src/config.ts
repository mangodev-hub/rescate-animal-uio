import dotenv from "dotenv";

dotenv.config();

const jwtSecret = process.env.JWT_SECRET;
if (!jwtSecret) {
  throw new Error(
    "Falta JWT_SECRET en el entorno (.env). Define un valor secreto antes de arrancar el backend.",
  );
}

const port = process.env.PORT || "3000";

const corsOrigins = (process.env.CORS_ORIGIN || "http://localhost:5173")
  .split(",")
  .map((origin) => origin.trim())
  .filter(Boolean);

export const config = {
  jwtSecret,
  port,
  corsOrigins,
} as const;

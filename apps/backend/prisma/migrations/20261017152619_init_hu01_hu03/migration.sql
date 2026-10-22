-- CreateEnum
CREATE TYPE "Role" AS ENUM ('CIUDADANO', 'RESCATISTA', 'FUNDACION', 'ADMIN');

-- CreateEnum
CREATE TYPE "AccountStatus" AS ENUM ('ACTIVO', 'PENDIENTE_VERIFICACION');

-- CreateEnum
CREATE TYPE "VerificationStatus" AS ENUM ('VERIFICADO', 'POR_VERIFICAR', 'DESCARTADO');

-- CreateTable
CREATE TABLE "users" (
    "id" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "password_hash" TEXT,
    "name" TEXT NOT NULL,
    "role" "Role" NOT NULL DEFAULT 'CIUDADANO',
    "status" "AccountStatus" NOT NULL DEFAULT 'ACTIVO',
    "phone" TEXT,
    "coverage_zone" TEXT,
    "auth_provider" TEXT NOT NULL DEFAULT 'LOCAL',
    "remember_me" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "reports" (
    "id" TEXT NOT NULL,
    "photo_url" TEXT NOT NULL,
    "is_animal_detected" BOOLEAN NOT NULL DEFAULT true,
    "confidence_score" DOUBLE PRECISION NOT NULL DEFAULT 1.0,
    "detected_label" TEXT,
    "verification_status" "VerificationStatus" NOT NULL DEFAULT 'VERIFICADO',
    "discard_reason" TEXT,
    "description" TEXT,
    "status" TEXT NOT NULL DEFAULT 'REPORTADO',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "reports_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "users_email_key" ON "users"("email");

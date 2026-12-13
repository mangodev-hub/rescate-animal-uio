// Crea cuentas de prueba y la cuenta ADMIN en Supabase Auth (ya confirmadas, sin enviar
// correos) y ajusta su perfil en public.users. Requiere SUPABASE_URL y SUPABASE_SECRET_KEY.
//
//   pnpm seed
import "dotenv/config";
import { PrismaClient, type AccountStatus, type Role } from "@prisma/client";
import { createClient } from "@supabase/supabase-js";

const url = process.env.SUPABASE_URL?.trim();
const secretKey = process.env.SUPABASE_SECRET_KEY?.trim();
if (!url || !secretKey) {
  throw new Error("Define SUPABASE_URL y SUPABASE_SECRET_KEY en .env antes de ejecutar el seed.");
}

const supabase = createClient(url, secretKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});
const prisma = new PrismaClient();

interface SeedAccount {
  email: string;
  password: string;
  name: string;
  role: Role;
  status: AccountStatus;
  phone?: string;
  coverageZone?: string;
}

/** Crea la cuenta (o actualiza su contraseña si ya existía) y fija rol y estado. */
async function upsertAccount(account: SeedAccount) {
  const email = account.email.trim().toLowerCase();
  let id: string;

  const created = await supabase.auth.admin.createUser({
    email,
    password: account.password,
    email_confirm: true,
    user_metadata: {
      name: account.name,
      role: account.role === "ADMIN" ? "CIUDADANO" : account.role,
      phone: account.phone,
      coverage_zone: account.coverageZone,
    },
  });
  if (created.data.user) {
    id = created.data.user.id;
  } else {
    const existing = await prisma.user.findUnique({ where: { email } });
    if (!existing) throw created.error ?? new Error(`No se pudo crear ${email}`);
    id = existing.id;
    const updated = await supabase.auth.admin.updateUserById(id, {
      password: account.password,
      email_confirm: true,
    });
    if (updated.error) throw updated.error;
  }

  // El trigger ya creó el perfil; aquí se fija el rol/estado finales (ADMIN no es autoasignable).
  await prisma.user.update({
    where: { id },
    data: {
      name: account.name,
      role: account.role,
      status: account.status,
      phone: account.phone ?? null,
      coverageZone: account.coverageZone ?? null,
      profileCompleted: true,
    },
  });
  console.log(`  ✓ ${email} (${account.role}, ${account.status})`);
}

async function main() {
  const DEFAULT_DEMO_PASSWORD = "HuellasDemo2026";
  const demoPassword = process.env.SEED_DEMO_PASSWORD?.trim() || DEFAULT_DEMO_PASSWORD;
  if (demoPassword.length < 8) throw new Error("SEED_DEMO_PASSWORD debe tener al menos 8 caracteres.");
  // La clave por defecto es pública (está en la documentación): en producción crearía
  // un rescatista verificado al que cualquiera podría entrar.
  if (process.env.NODE_ENV === "production" && demoPassword === DEFAULT_DEMO_PASSWORD) {
    throw new Error(
      "En producción define SEED_DEMO_PASSWORD con una clave propia (o no ejecutes el seed de demostración).",
    );
  }

  console.log("Cuentas de prueba:");
  await upsertAccount({
    email: "rescatista@quito.ec",
    password: demoPassword,
    name: "Fundación Patitas Quito (Verificado)",
    role: "RESCATISTA",
    status: "ACTIVO",
    phone: "0991234567",
    coverageZone: "Norte - La Carolina / Iñaquito",
  });
  await upsertAccount({
    email: "pendiente@quito.ec",
    password: demoPassword,
    name: "Rescatista Nuevo (Sin Verificar)",
    role: "RESCATISTA",
    status: "PENDIENTE_VERIFICACION",
    phone: "0987654321",
    coverageZone: "Sur - Quitumbe",
  });
  await upsertAccount({
    email: "ciudadano@quito.ec",
    password: demoPassword,
    name: "Carlos Ciudadano",
    role: "CIUDADANO",
    status: "ACTIVO",
  });
  console.log(`Contraseña de las cuentas de prueba: ${demoPassword}`);

  // Administrador (RF01): sus credenciales solo viven en el .env de quien administra.
  const adminEmail = process.env.ADMIN_EMAIL?.trim();
  const adminPassword = process.env.ADMIN_PASSWORD;
  if (!adminEmail || !adminPassword) {
    console.log("ADMIN_EMAIL / ADMIN_PASSWORD no definidos: no se creó la cuenta de administrador.");
    return;
  }
  if (adminPassword.length < 8) throw new Error("ADMIN_PASSWORD debe tener al menos 8 caracteres.");
  await upsertAccount({
    email: adminEmail,
    password: adminPassword,
    name: process.env.ADMIN_NAME?.trim() || "Administrador Huellas UIO",
    role: "ADMIN",
    status: "ACTIVO",
  });
  console.log(`Cuenta de administrador lista: ${adminEmail}`);
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => await prisma.$disconnect());

import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcrypt';

const prisma = new PrismaClient();

async function main() {
  const passwordHash = await bcrypt.hash('123456', 10);

  await prisma.user.upsert({
    where: { email: 'rescatista@quito.ec' },
    update: {},
    create: {
      email: 'rescatista@quito.ec',
      name: 'Fundación Patitas Quito (Verificado)',
      passwordHash,
      role: 'RESCATISTA',
      status: 'ACTIVO',
      phone: '0991234567',
      coverageZone: 'Norte - La Carolina / Iñaquito',
    },
  });

  await prisma.user.upsert({
    where: { email: 'pendiente@quito.ec' },
    update: {},
    create: {
      email: 'pendiente@quito.ec',
      name: 'Rescatista Nuevo (Sin Verificar)',
      passwordHash,
      role: 'RESCATISTA',
      status: 'PENDIENTE_VERIFICACION',
      phone: '0987654321',
      coverageZone: 'Sur - Quitumbe',
    },
  });

  await prisma.user.upsert({
    where: { email: 'ciudadano@quito.ec' },
    update: {},
    create: {
      email: 'ciudadano@quito.ec',
      name: 'Carlos Ciudadano',
      passwordHash,
      role: 'CIUDADANO',
      status: 'ACTIVO',
    },
  });

  console.log('Usuarios de prueba creados con contraseñas cifradas en Bcrypt (clave: 123456)');
}

main()
  .catch((e) => console.error(e))
  .finally(async () => await prisma.$disconnect());
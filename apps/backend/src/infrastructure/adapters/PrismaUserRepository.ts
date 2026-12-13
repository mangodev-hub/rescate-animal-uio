import { Prisma, type PrismaClient } from "@prisma/client";
import { NotFoundError } from "../../domain/errors";
import { VERIFIABLE_ROLES, type AccountStatus, type User } from "../../domain/user";
import type {
  AccountListFilter,
  ManagedAccount,
  UserChanges,
  UserRepositoryPort,
} from "../../application/ports/UserRepositoryPort";

/** Perfiles de `public.users` (1:1 con `auth.users` de Supabase). */
export class PrismaUserRepository implements UserRepositoryPort {
  constructor(private readonly prisma: PrismaClient) {}

  findById(id: string): Promise<User | null> {
    // Un id que no es UUID nunca existe (y Postgres rechazaría la consulta).
    if (!UUID.test(id)) return Promise.resolve(null);
    return this.prisma.user.findUnique({ where: { id } });
  }

  async update(id: string, changes: UserChanges): Promise<User> {
    if (!UUID.test(id)) throw new NotFoundError("La cuenta no existe.");
    try {
      return await this.prisma.user.update({ where: { id }, data: changes });
    } catch (error) {
      if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === "P2025") {
        throw new NotFoundError("La cuenta no existe.");
      }
      throw error;
    }
  }

  listVerifiable(status?: AccountStatus): Promise<ManagedAccount[]> {
    return this.listAccounts({ status, includeAll: false });
  }

  async listAccounts(filter: AccountListFilter = {}): Promise<ManagedAccount[]> {
    const where: Prisma.UserWhereInput = { isAnonymous: false };
    if (filter.role) {
      where.role = filter.role;
    } else if (!filter.includeAll) {
      where.role = { in: [...VERIFIABLE_ROLES] };
    }
    if (filter.status) {
      where.status = filter.status;
    }

    const users = await this.prisma.user.findMany({
      where,
      // PENDIENTE_VERIFICACION primero; luego por antigüedad.
      orderBy: [{ status: "desc" }, { createdAt: "asc" }],
      include: { _count: { select: { reports: true } } },
    });
    return users.map(({ _count, ...user }) => ({ ...user, reportsCount: _count.reports }));
  }
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

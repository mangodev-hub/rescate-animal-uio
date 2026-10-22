import { ArrowRight, Building2, Eye, EyeOff, Heart, Info, LockKeyhole, LogOut, Mail, UserCheck, UserRound } from 'lucide-react';
import type { UserInfo } from '../../types';
interface Props {
  user: UserInfo | null;
  authMode: 'LOGIN' | 'REGISTER' | 'FORGOT';
  setAuthMode: React.Dispatch<React.SetStateAction<'LOGIN' | 'REGISTER' | 'FORGOT'>>;
  authFeedback: { type: 'ok' | 'err'; text: string } | null;
  setAuthFeedback: React.Dispatch<React.SetStateAction<{ type: 'ok' | 'err'; text: string } | null>>;
  authRole: 'CIUDADANO' | 'RESCATISTA' | 'FUNDACION';
  setAuthRole: React.Dispatch<React.SetStateAction<'CIUDADANO' | 'RESCATISTA' | 'FUNDACION'>>;
  name: string; setName: React.Dispatch<React.SetStateAction<string>>;
  email: string; setEmail: React.Dispatch<React.SetStateAction<string>>;
  password: string; setPassword: React.Dispatch<React.SetStateAction<string>>;
  phone: string; setPhone: React.Dispatch<React.SetStateAction<string>>;
  coverageZone: string; setCoverageZone: React.Dispatch<React.SetStateAction<string>>;
  rememberMe: boolean; setRememberMe: React.Dispatch<React.SetStateAction<boolean>>;
  showPassword: boolean; setShowPassword: React.Dispatch<React.SetStateAction<boolean>>;
  handleLogout: () => void;
  handleAuthSubmit: (event: React.FormEvent) => Promise<void>;
  handleSocialLogin: (provider: 'GOOGLE' | 'FACEBOOK') => Promise<void>;
}

const inputClass =
  'w-full rounded-xl border border-line bg-surface px-3 py-2.5 text-sm text-ink placeholder:text-muted/70 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-focus focus-visible:ring-offset-1';
const btnBase =
  'inline-flex min-h-[46px] items-center justify-center rounded-xl text-sm font-semibold select-none touch-manipulation transition-all duration-200 focus-visible:ring-2 focus-visible:ring-focus active:scale-[0.98]';

export default function AuthPage({
  user, authMode, setAuthMode, authFeedback, setAuthFeedback, authRole, setAuthRole,
  name, setName, email, setEmail, password, setPassword, phone, setPhone, coverageZone,
  setCoverageZone, rememberMe, setRememberMe, showPassword, setShowPassword,
  handleLogout, handleAuthSubmit, handleSocialLogin,
}: Props) {
  return <>
    <div className="mx-auto my-6 w-full max-w-[720px] rounded-3xl border border-line bg-surface p-4 shadow-lift sm:my-10 sm:p-7">
      {user ? (
        <div className="space-y-4">
          <div className="flex items-center justify-between gap-4 border-b border-line pb-4">
            <div>
              <span className="mb-1 block text-[11px] font-semibold uppercase tracking-wide text-forest-deep">Mi cuenta</span>
              <h2 className="font-display text-lg font-semibold tracking-tight text-ink">Hola, {user.name}</h2>
              <p className="text-xs text-muted">Tu sesión está activa y protegida.</p>
            </div>
            <button
              type="button"
              onClick={handleLogout}
              className="inline-flex items-center gap-2 min-h-[44px] rounded-lg border border-brick-line bg-brick-soft px-3 text-[13px] font-semibold text-brick hover:border-brick select-none touch-manipulation transition-all duration-150 active:scale-[0.98]"
            >
              <LogOut className="h-4 w-4" aria-hidden="true" /> <span className="hidden sm:inline">Cerrar sesión</span>
            </button>
          </div>

          <div className="grid gap-3 rounded-lg border border-line bg-sand p-4">
            {[
              ['Nombre', user.name],
              ['Correo', user.email],
            ].map(([label, value]) => (
              <p key={label} className="flex items-center justify-between gap-4 text-sm text-muted">
                <span className="text-muted">{label}</span>
                <strong className="text-right font-medium text-ink">{value}</strong>
              </p>
            ))}
            <p className="flex items-center justify-between gap-4 text-sm text-muted">
              <span className="text-muted">Rol</span>
              <strong className="rounded-md bg-forest-soft px-2 py-0.5 font-mono text-xs text-forest-deep">{user.role}</strong>
            </p>
            <p className="flex items-center justify-between gap-4 text-sm text-muted">
              <span className="text-muted">Estado de cuenta</span>
              <span className={`rounded-md px-2 py-0.5 text-xs font-semibold ${
                user.status === 'ACTIVO' ? 'bg-forest-soft text-forest-deep' : 'bg-warm text-terracotta-deep'
              }`}>
                {user.status}
              </span>
            </p>
            {user.coverageZone && (
              <p className="flex items-center justify-between gap-4 text-sm text-muted">
                <span className="text-muted">Zona de atención</span>
                <strong className="text-right font-medium text-ink">{user.coverageZone}</strong>
              </p>
            )}
          </div>
        </div>
      ) : (
        <>
          <div className="flex items-start gap-4 rounded-2xl border border-forest-soft bg-forest-tint p-4 sm:p-5">
            <div className="grid h-12 w-12 shrink-0 place-items-center rounded-xl bg-primary text-white">
              <Heart className="h-6 w-6" aria-hidden="true" />
            </div>
            <div>
              <h2 className="font-display text-lg font-bold tracking-tight text-ink">Bienvenido</h2>
            </div>
          </div>

          <div className="mt-6 flex gap-2 border-b border-line pb-3">
            {([['LOGIN', 'Iniciar Sesión'], ['REGISTER', 'Registrarse con Rol']] as const).map(([mode, label]) => (
              <button
                key={mode}
                type="button"
                onClick={() => { setAuthMode(mode); setAuthFeedback(null); }}
                className={`flex-1 ${btnBase} min-h-[40px] px-3 ${
                  authMode === mode ? 'bg-primary text-white' : 'border border-line bg-sand text-muted hover:bg-forest-tint'
                }`}
              >
                {label}
              </button>
            ))}
          </div>

          <div className="mt-4 flex items-center justify-between text-sm font-semibold text-ink">
            <span>Tipo de perfil</span>
          </div>
          <div className="mt-2 grid grid-cols-3 gap-2">
            {([
              ['RESCATISTA', 'Rescatista certificado'],
              ['FUNDACION', 'Fundación'],
              ['CIUDADANO', 'Ciudadano alerta'],
            ] as const).map(([role, label]) => (
              <button
                type="button"
                key={role}
                onClick={() => setAuthRole(role)}
                className={`flex min-h-[100px] flex-col items-center justify-center gap-2 rounded-xl border p-2 text-center text-xs font-medium select-none touch-manipulation transition-all duration-200 focus-visible:ring-2 focus-visible:ring-focus active:scale-[0.98] ${
                  authRole === role
                    ? 'border-forest bg-forest text-white'
                    : 'border-line bg-sand text-ink hover:border-forest-soft hover:bg-forest-tint'
                }`}
              >
                <span className={`grid h-10 w-10 place-items-center rounded-lg ${
                  authRole === role ? 'bg-white/15 text-white' : 'bg-forest-soft text-forest-deep'
                }`}>
                  {role === 'RESCATISTA' && <UserCheck className="h-6 w-6" aria-hidden="true" />}
                  {role === 'FUNDACION' && <Building2 className="h-6 w-6" aria-hidden="true" />}
                  {role === 'CIUDADANO' && <UserRound className="h-6 w-6" aria-hidden="true" />}
                </span>
                <span>{label}</span>
              </button>
            ))}
          </div>
          <div className="mt-2 flex items-start gap-2.5 rounded-lg bg-forest-tint p-3 text-xs leading-relaxed text-muted">
            <Info className="h-4 w-4 shrink-0 text-forest-deep" aria-hidden="true" />
            <span>Los rescatistas certificados acceden a la hoja de ruta y geolocalización prioritaria.</span>
          </div>

          <div className="mt-3 rounded-lg border border-line bg-sand p-3">
            <p className="mb-2 text-xs font-semibold text-ink">Accesos de prueba</p>
            <div className="flex flex-wrap gap-2">
              {authRole === 'RESCATISTA' && (
                <>
                  <button
                    type="button"
                    onClick={() => { setAuthMode('LOGIN'); setEmail('rescatista@quito.ec'); setPassword('123456'); }}
                    className="inline-flex items-center min-h-[36px] rounded-md border border-forest-soft bg-white px-2.5 text-xs font-medium text-forest-deep hover:bg-forest-soft select-none touch-manipulation transition-all duration-150 active:scale-[0.98]"
                  >
                    Rescatista verificado
                  </button>
                  <button
                    type="button"
                    onClick={() => { setAuthMode('LOGIN'); setEmail('pendiente@quito.ec'); setPassword('123456'); }}
                    className="inline-flex items-center min-h-[36px] rounded-md border border-forest-soft bg-white px-2.5 text-xs font-medium text-forest-deep hover:bg-forest-soft select-none touch-manipulation transition-all duration-150 active:scale-[0.98]"
                  >
                    Rescatista pendiente
                  </button>
                </>
              )}
              {authRole === 'CIUDADANO' && (
                <button
                  type="button"
                  onClick={() => { setAuthMode('LOGIN'); setEmail('ciudadano@quito.ec'); setPassword('123456'); }}
                  className="inline-flex items-center min-h-[36px] rounded-md border border-forest-soft bg-white px-2.5 text-xs font-medium text-forest-deep hover:bg-forest-soft select-none touch-manipulation transition-all duration-150 active:scale-[0.98]"
                >
                  Ciudadano
                </button>
              )}
              {authRole === 'FUNDACION' && (
                <span className="text-xs text-muted">No hay una cuenta de Fundación en el seed.</span>
              )}
            </div>
          </div>

          {authFeedback && (
            <div             className={`mt-4 rounded-xl border p-3 text-sm font-medium ${
              authFeedback.type === 'ok'
                ? 'border-forest-soft bg-forest-tint text-forest-deep'
                : 'border-brick-line bg-brick-soft text-brick'
            }`}>
              {authFeedback.text}
            </div>
          )}

          <form onSubmit={handleAuthSubmit} className="mt-4 space-y-3.5 text-sm">
            {authMode === 'REGISTER' && (
              <>
                <div>
                  <label className="mb-1 block font-medium text-muted">Selecciona tu rol</label>
                  <div className="grid grid-cols-3 gap-2">
                    {(['CIUDADANO', 'RESCATISTA', 'FUNDACION'] as const).map((r) => (
                      <button
                        type="button"
                        key={r}
                        onClick={() => setAuthRole(r)}
                        className={`min-h-[40px] rounded-lg border text-xs font-semibold select-none touch-manipulation transition-all duration-150 active:scale-[0.98] ${
                          authRole === r
                            ? 'border-forest bg-forest-tint text-forest-deep'
                            : 'border-line text-muted hover:bg-sand'
                        }`}
                      >
                        {r === 'FUNDACION' ? 'FUNDACIÓN' : r}
                      </button>
                    ))}
                  </div>
                </div>

                <div>
                  <label className="mb-1 block font-medium text-muted">Nombre completo o Fundación</label>
                  <input
                    type="text"
                    required
                    value={name}
                    onChange={(e) => setName(e.target.value)}
                    className={inputClass}
                    placeholder="Ej: Carlos Puente / Fundación Patitas"
                  />
                </div>

                {(authRole === 'RESCATISTA' || authRole === 'FUNDACION') && (
                  <div className="space-y-3 rounded-lg border border-warm-line bg-warm p-3">
                    <p className="text-xs font-semibold text-terracotta-deep">
                      Datos obligatorios para Rescatista/Fundación (quedará pendiente de verificación):
                    </p>
                    <div>
                      <label className="mb-1 block text-xs font-medium text-muted">Teléfono de contacto</label>
                      <input
                        type="text"
                        required
                        value={phone}
                        onChange={(e) => setPhone(e.target.value)}
                        className={inputClass}
                        placeholder="0991234567"
                      />
                    </div>
                    <div>
                      <label className="mb-1 block text-xs font-medium text-muted">Zona de atención en Quito</label>
                      <input
                        type="text"
                        required
                        value={coverageZone}
                        onChange={(e) => setCoverageZone(e.target.value)}
                        className={inputClass}
                        placeholder="Ej: Norte - La Carolina, Calderón..."
                      />
                    </div>
                  </div>
                )}
              </>
            )}

            <div>
              <div className="flex items-baseline justify-between gap-3">
                <label className="mb-1 font-medium text-muted">Correo electrónico</label>
                <span className="text-xs text-muted/70">Institucional o personal</span>
              </div>
              <div className="flex items-center overflow-hidden rounded-xl border border-line bg-surface transition-colors duration-150 focus-within:border-forest">
                <Mail className="ml-3 mr-1 h-5 w-5 shrink-0 text-muted/70" aria-hidden="true" />
                <input
                  type="email"
                  required
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  placeholder="patrulla.centro@quitoanimal.org"
                  className="auth-field-input min-w-0 flex-1 border-0 bg-transparent px-3 py-2.5 text-sm text-ink placeholder:text-muted/70"
                />
              </div>
            </div>

            {authMode !== 'FORGOT' && (
              <div>
                <div className="flex items-baseline justify-between gap-3">
                  <label className="mb-1 font-medium text-muted">Contraseña</label>
                  {authMode === 'LOGIN' && (
                    <button
                      type="button"
                      onClick={() => setAuthMode('FORGOT')}
                      className="text-xs font-medium text-muted hover:text-forest-deep select-none touch-manipulation transition-colors duration-150"
                    >
                      ¿Olvidaste tu contraseña?
                    </button>
                  )}
                </div>
                <div className="flex items-center overflow-hidden rounded-xl border border-line bg-surface transition-colors duration-150 focus-within:border-forest">
                  <LockKeyhole className="ml-3 mr-1 h-5 w-5 shrink-0 text-muted/70" aria-hidden="true" />
                  <input
                    type={showPassword ? 'text' : 'password'}
                    required
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    placeholder="••••••••••••••••"
                    className="auth-field-input min-w-0 flex-1 border-0 bg-transparent px-3 py-2.5 text-sm text-ink placeholder:text-muted/70"
                  />
                  <button
                    type="button"
                    onClick={() => setShowPassword((visible) => !visible)}
                    aria-label={showPassword ? 'Ocultar contraseña' : 'Mostrar contraseña'}
                    className="mr-2 grid h-9 w-9 shrink-0 place-items-center rounded-md text-muted hover:text-ink select-none touch-manipulation transition-colors duration-150"
                  >
                    {showPassword ? <EyeOff className="h-5 w-5" aria-hidden="true" /> : <Eye className="h-5 w-5" aria-hidden="true" />}
                  </button>
                </div>
              </div>
            )}

            {authMode === 'LOGIN' && (
              <div className="flex items-center justify-between text-xs">
                <label className="inline-flex items-center gap-2 text-muted">
                  <input
                    type="checkbox"
                    checked={rememberMe}
                    onChange={(e) => setRememberMe(e.target.checked)}
                    className="h-4 w-4 rounded border-line text-forest focus-visible:ring-2 focus-visible:ring-forest focus-visible:ring-offset-1"
                  />
                  Recordarme
                </label>
              </div>
            )}

            <button
              type="submit"
              className={`${btnBase} w-full gap-2 bg-primary px-4 text-white shadow-sm hover:bg-primary-hover`}
            >
              {authMode === 'LOGIN'
                ? 'Ingresar a mi Cuenta'
                : authMode === 'REGISTER'
                ? 'Crear Cuenta'
                : 'Enviar enlace de recuperación'}
              <ArrowRight className="h-5 w-5" aria-hidden="true" />
            </button>
          </form>

          <div className="mt-4 space-y-2 border-t border-line pt-3">
            <p className="flex items-center gap-3 text-xs font-semibold uppercase tracking-wide text-muted">
              <span className="h-px flex-1 bg-line" aria-hidden="true" />
              O accede con
              <span className="h-px flex-1 bg-line" aria-hidden="true" />
            </p>
            <div className="grid grid-cols-2 gap-2 text-xs font-semibold">
              <button
                type="button"
                onClick={() => handleSocialLogin('GOOGLE')}
                className={`${btnBase} min-h-[44px] gap-1.5 border border-line bg-white text-ink hover:bg-sand`}
              >
                <strong className="text-base font-bold text-[#4285f4]">G</strong> Google
              </button>
              <button
                type="button"
                onClick={() => handleSocialLogin('FACEBOOK')}
                className={`${btnBase} min-h-[44px] gap-1.5 border border-line bg-white text-ink hover:bg-sand`}
              >
                <strong className="text-base font-bold text-[#1877f2]" style={{ fontFamily: 'Arial, sans-serif' }}>f</strong> Facebook
              </button>
            </div>
          </div>
        </>
      )}
    </div>
  </>;
}

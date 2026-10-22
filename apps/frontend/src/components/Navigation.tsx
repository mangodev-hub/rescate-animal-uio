import { Camera, CircleUserRound, PawPrint, Siren, Smartphone } from 'lucide-react';
import type { Tab } from '../types';

interface HeaderProps {
  activeTab: Tab;
  setActiveTab: (tab: Tab) => void;
  handleInstallPWA: () => Promise<void>;
}

export function Header({ activeTab, setActiveTab, handleInstallPWA }: HeaderProps) {
  return (
    <header className="sticky top-0 z-20 border-b border-line bg-canvas/95 text-ink shadow-sm backdrop-blur-md">
      <div className="mx-auto flex max-w-[1120px] flex-col gap-3 px-2.5 py-3 sm:px-6 sm:py-3.5 lg:flex-row lg:items-center lg:justify-between lg:gap-3">
        <div className="flex min-w-0 shrink items-center gap-2.5">
          <div className="grid h-9 w-9 shrink-0 place-items-center rounded-2xl bg-primary text-white shadow-sm sm:h-10 sm:w-10">
            <PawPrint className="h-5 w-5" />
          </div>
          <div className="min-w-0">
            <h1 className="truncate font-display text-base font-bold leading-tight tracking-tight text-forest-deep">
              <span className="lg:hidden">HUELLASUIO</span>
              <span className="hidden lg:inline">Huellas UIO</span>
            </h1>
            <p className="hidden truncate text-[11px] leading-tight text-muted lg:block">Rescate de fauna urbana</p>
          </div>
        </div>

        <div className={`grid w-full gap-1.5 lg:flex lg:w-auto lg:shrink-0 ${
          activeTab === 'REPORT' ? 'grid-cols-2' : 'grid-cols-3'
        }`}>
          {activeTab !== 'REPORT' && (
            <button
              type="button"
              onClick={() => setActiveTab('REPORT')}
              aria-label="Reportar un animal"
              title="Reportar un animal"
              className="inline-flex h-10 w-full items-center justify-center gap-1 rounded-xl bg-accent px-1.5 text-[11px] font-semibold whitespace-nowrap text-white shadow-sm transition-all duration-200 hover:bg-terracotta-deep focus-visible:ring-2 focus-visible:ring-focus active:scale-[0.98] sm:px-3 sm:text-[12px] lg:h-10 lg:w-auto"
            >
              <Siren className="h-4 w-4 sm:h-[18px] sm:w-[18px]" aria-hidden="true" />
              <span className="max-lg:hidden">Reportar</span>
            </button>
          )}

          <button
            type="button"
            onClick={() => setActiveTab('AUTH')}
            aria-label="Ingresar a mi cuenta"
            title="Ingresar a mi cuenta"
            className="inline-flex h-10 w-full items-center justify-center gap-1 rounded-xl border border-line bg-surface px-1.5 text-[11px] font-semibold whitespace-nowrap text-ink transition-all duration-200 hover:border-forest-soft hover:bg-forest-tint focus-visible:ring-2 focus-visible:ring-focus active:scale-[0.98] sm:px-3 sm:text-[12px] lg:h-10 lg:w-auto"
          >
            <CircleUserRound className="h-4 w-4 sm:h-[19px] sm:w-[19px]" aria-hidden="true" />
            <span className="max-lg:hidden">Ingresar</span>
          </button>

          <button
            type="button"
            onClick={handleInstallPWA}
            aria-label="Instalar aplicación"
            title="Instalar aplicación"
            className="inline-flex h-10 w-full items-center justify-center gap-1 rounded-xl border border-forest-soft bg-forest-tint px-1.5 text-[11px] font-semibold whitespace-nowrap text-forest-deep transition-all duration-200 hover:bg-forest-soft focus-visible:ring-2 focus-visible:ring-focus active:scale-[0.98] sm:px-3 sm:text-[12px] lg:h-10 lg:w-auto"
          >
            <Smartphone className="h-4 w-4 sm:h-[18px] sm:w-[18px]" aria-hidden="true" />
            <span className="max-lg:hidden">Instalar app</span>
          </button>
        </div>
      </div>
    </header>
  );
}

interface BottomNavProps { activeTab: Tab; setActiveTab: (tab: Tab) => void; }

const BOTTOM_ITEMS: { id: Tab; label: string; icon: typeof Camera }[] = [
  { id: 'REPORT', label: 'Reportar', icon: Camera },
  { id: 'RESCUER', label: 'Casos', icon: PawPrint },
  { id: 'AUTH', label: 'Mi Cuenta', icon: CircleUserRound },
];

export function BottomNav({ activeTab, setActiveTab }: BottomNavProps) {
  return (
    <nav
      className="fixed inset-x-0 bottom-0 z-30 grid grid-cols-3 border-t border-line bg-surface/95 pb-[env(safe-area-inset-bottom)] shadow-[0_-8px_24px_rgb(28_36_33_/_0.08)] backdrop-blur-md lg:hidden"
      aria-label="Navegación principal"
    >
      {BOTTOM_ITEMS.map(({ id, label, icon: Icon }) => {
        const active = activeTab === id;
        return (
          <button
            key={id}
            type="button"
            onClick={() => setActiveTab(id)}
            className={`flex min-h-[58px] flex-col items-center justify-center gap-1 py-2 select-none touch-manipulation transition-all duration-200 focus-visible:ring-2 focus-visible:ring-focus active:scale-[0.98] ${
              active ? 'bg-forest-tint text-forest-deep font-semibold' : 'text-muted font-medium hover:bg-sand hover:text-forest'
            }`}
          >
            <Icon className="w-5 h-5" aria-hidden="true" />
            <span className="text-[11px]">{label}</span>
          </button>
        );
      })}
    </nav>
  );
}

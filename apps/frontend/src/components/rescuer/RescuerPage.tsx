import { Eye, Trash2, UserCheck } from 'lucide-react';
import { getImageUrl } from '../../lib/api';
import type { ReportSummary } from '../../types';
interface Props {
  token: string | null;
  filterPorVerificar: boolean;
  setFilterPorVerificar: React.Dispatch<React.SetStateAction<boolean>>;
  rescuerError: string | null;
  rescuerReports: ReportSummary[];
  handleDiscardReport: (id: string) => Promise<void>;
}

const statusStyles: Record<string, string> = {
  POR_VERIFICAR: 'bg-warm text-terracotta-deep',
  DESCARTADO: 'bg-brick-soft text-brick',
  VERIFICADO: 'bg-forest-soft text-forest-deep',
};

export default function RescuerPage({
  token, filterPorVerificar, setFilterPorVerificar, rescuerError, rescuerReports, handleDiscardReport,
}: Props) {
  return <>
    <div className="mx-auto my-6 w-full max-w-[960px] rounded-3xl border border-line bg-surface p-4 shadow-lift sm:my-10 sm:p-7">
      <div className="flex flex-col gap-3 border-b border-line pb-4 sm:flex-row sm:items-center sm:justify-between">
        <div>
          <span className="mb-1 inline-flex w-fit rounded-full bg-forest-tint px-2.5 py-1 text-[10px] font-bold uppercase tracking-wider text-forest-deep">
            Gestión de casos
          </span>
          <h2 className="flex items-center gap-2 font-display text-xl font-semibold tracking-tight text-ink">
            <span className="grid h-9 w-9 place-items-center rounded-xl bg-forest-tint"><UserCheck className="h-5 w-5 text-forest" aria-hidden="true" /></span> Panel de Rescatista Verificado
          </h2>
          <p className="text-xs text-muted">
            Revisión de reportes pendientes y descarte de casos que no correspondan a un animal
          </p>
        </div>
        {token && (
          <button
            type="button"
            onClick={() => setFilterPorVerificar(!filterPorVerificar)}
            aria-label={filterPorVerificar ? 'Mostrar todos los casos' : 'Mostrar solo casos por verificar'}
            className={`inline-flex w-full items-center gap-2 ${'min-h-[46px]'} rounded-xl border px-3 text-left select-none touch-manipulation transition-all duration-200 focus-visible:ring-2 focus-visible:ring-focus active:scale-[0.98] sm:w-auto ${
              filterPorVerificar
                ? 'border-forest bg-forest-tint text-forest-deep'
                : 'border-line bg-sand text-muted hover:bg-forest-tint'
            }`}
          >
            <Eye className="w-3.5 h-3.5" aria-hidden="true" />
            <span className="text-[11px] font-medium text-muted">Filtro</span>
            <span className="flex-1 text-xs font-semibold">{filterPorVerificar ? 'Por verificar' : 'Todos los casos'}</span>
            <span className="text-base leading-none text-muted" aria-hidden="true">⌄</span>
          </button>
        )}
      </div>

      {!token && (
        <div className="mt-4 rounded-xl border border-warm-line bg-warm p-4 text-sm text-terracotta-deep">
          Debes iniciar sesión en la pestaña <strong className="font-semibold">Cuenta / Rol</strong> como Rescatista Verificado para acceder a este panel.
        </div>
      )}

      {rescuerError && (
        <div className="mt-4 rounded-xl border border-brick-line bg-brick-soft p-4 text-sm font-semibold text-brick">
          {rescuerError}
        </div>
      )}

      {token && !rescuerError && (
        <div className="mt-5 space-y-3">
          {rescuerReports.length === 0 ? (
            <div className="rounded-2xl border border-dashed border-line bg-surface-subtle px-4 py-10 text-center text-sm text-muted">No hay reportes en esta vista actualmente.</div>
          ) : (
            rescuerReports.map((rep) => (
              <div
                key={rep.id}
                className="flex flex-col items-start justify-between gap-4 rounded-2xl border border-line bg-surface-subtle p-3.5 transition-all duration-200 hover:border-forest-mist hover:bg-forest-tint sm:flex-row sm:items-center"
              >
                <div className="flex items-center gap-3">
                  <img
                    src={getImageUrl(rep.photoUrl)}
                    alt="Reporte"
                    className="aspect-square h-20 w-20 shrink-0 rounded-xl border border-line bg-sand object-contain"
                  />
                  <div className="space-y-1 text-xs">
                    <span className={`inline-block rounded-md px-2 py-0.5 font-semibold tabular-nums ${statusStyles[rep.verificationStatus] ?? 'bg-forest-soft text-forest-deep'}`}>
                      Estado: {rep.verificationStatus}
                    </span>
                    <p className="font-medium text-ink">{rep.description}</p>
                    <p className="text-muted tabular-nums">
                      Etiqueta IA: {rep.detectedLabel} · Confianza: {Math.round((rep.confidenceScore ?? 0) * 100)}%
                    </p>
                    {rep.discardReason && (
                      <p className="font-semibold text-brick">Motivo descarte: {rep.discardReason}</p>
                    )}
                  </div>
                </div>

                {rep.verificationStatus !== 'DESCARTADO' && (
                  <button
                    type="button"
                    onClick={() => handleDiscardReport(rep.id)}
                    className="inline-flex min-h-[46px] shrink-0 items-center gap-1.5 rounded-xl bg-brick px-3 text-xs font-semibold text-white shadow-sm hover:bg-brick-deep focus-visible:ring-2 focus-visible:ring-brick active:scale-[0.98]"
                  >
                    <Trash2 className="w-3.5 h-3.5" aria-hidden="true" /> Descartar: «no es un animal»
                  </button>
                )}
              </div>
            ))
          )}
        </div>
      )}
    </div>
  </>;
}

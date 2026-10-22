import { Camera, CheckCircle2, AlertTriangle, RefreshCw } from 'lucide-react';
import { getImageUrl } from '../../lib/api';
import type { PhotoUploadResponse } from '../../types';

interface Props {
  reportError: string | null;
  reportStep: 'STEP_1_PHOTO' | 'STEP_2_FORM' | 'STEP_3_DONE';
  uploadingPhoto: boolean;
  cameraInputRef: React.RefObject<HTMLInputElement | null>;
  fileInputRef: React.RefObject<HTMLInputElement | null>;
  handleFileSelected: (file?: File) => Promise<void>;
  photoData: PhotoUploadResponse | null;
  continuedAnyway: boolean;
  handleResetPhoto: () => void;
  description: string;
  setDescription: React.Dispatch<React.SetStateAction<string>>;
  handleSubmitFinalReport: (event: React.FormEvent) => Promise<void>;
  reportMessage: string | null;
  handleContinueAnyway: () => void;
  showNoAnimalModal: boolean;
}

export default function ReportPage({
  reportError, reportStep, uploadingPhoto, cameraInputRef, fileInputRef, handleFileSelected,
  photoData, continuedAnyway, handleResetPhoto, description, setDescription,
  handleSubmitFinalReport, reportMessage, handleContinueAnyway, showNoAnimalModal,
}: Props) {
  return <>
    <div className="grid items-center gap-8 py-6 lg:grid-cols-[minmax(0,1fr)_minmax(400px,520px)] lg:gap-20 lg:py-14">
      {reportError && (
        <div className="col-span-full mb-2 flex items-start gap-2 rounded-xl border border-brick-line bg-brick-soft p-3 text-sm font-medium text-brick">
          <AlertTriangle className="w-4 h-4 mt-px shrink-0" aria-hidden="true" />
          <span>{reportError}</span>
        </div>
      )}

      {reportStep === 'STEP_1_PHOTO' && (
        <>
          <section className="text-center lg:text-left lg:pl-4">
            
            <h2 className="mx-auto mt-4 max-w-[600px] font-display text-[clamp(2rem,3.5vw,3.25rem)] font-bold leading-[1.05] tracking-tight text-ink lg:mx-0">
              ¿Viste un animal en riesgo?
            </h2>
            <p className="mx-auto mt-4 max-w-[520px] text-base leading-relaxed text-muted lg:mx-0">
              Sube una foto y avisamos a los rescatistas cercanos. No necesitas cuenta.
            </p>
            <ol className="mx-auto mt-6 grid max-w-[330px] list-none gap-2.5 p-0 text-left lg:mx-0 lg:max-w-none">
              {[
                'Acércate solo si es seguro para ti.',
                'Procura que se vea el animal completo.',
                'Una foto es suficiente para empezar.',
              ].map((tip, index) => (
                <li key={tip} className="flex items-center gap-3 text-sm text-ink">
                  <span className="grid h-6 w-6 shrink-0 place-items-center rounded-full bg-forest-soft text-[11px] font-semibold text-forest-deep tabular-nums">
                    {index + 1}
                  </span>
                  {tip}
                </li>
              ))}
            </ol>
          </section>

          <div
            onDragOver={(e) => e.preventDefault()}
            onDrop={(e) => {
              e.preventDefault();
              handleFileSelected(e.dataTransfer.files?.[0]);
            }}
            className="relative flex min-h-[290px] flex-col items-center justify-center gap-4 rounded-3xl border border-dashed border-forest-mist bg-surface p-5 text-center shadow-card transition-all duration-300 ease-out hover:border-forest hover:bg-forest-tint lg:min-h-[390px] lg:p-10"
          >
            <button
              type="button"
              disabled={uploadingPhoto}
              onClick={() => cameraInputRef.current?.click()}
              aria-label="Agregar foto con la cámara"
              className="grid h-[10.75rem] w-[10.75rem] place-items-center rounded-full bg-primary text-white shadow-lift select-none touch-manipulation transition-all duration-300 ease-out hover:scale-[1.04] focus-visible:ring-4 focus-visible:ring-forest-mist active:scale-[0.98] disabled:pointer-events-none disabled:opacity-60 lg:h-36 lg:w-36 lg:shadow-sm"
            >
              <span className="flex flex-col items-center gap-2">
                <Camera className="h-8 w-8 lg:h-7 lg:w-7" aria-hidden="true" />
                <span className="text-sm font-semibold">Agregar foto</span>
              </span>
            </button>

            <input
              ref={cameraInputRef}
              type="file"
              accept="image/*"
              capture="environment"
              className="hidden"
              onChange={(e) => {
                const file = e.target.files?.[0];
                e.currentTarget.value = '';
                handleFileSelected(file);
              }}
            />

            <input
              ref={fileInputRef}
              type="file"
              accept="image/jpeg,image/png"
              className="hidden"
              onChange={(e) => {
                const file = e.target.files?.[0];
                e.currentTarget.value = '';
                handleFileSelected(file);
              }}
            />

            <button
              type="button"
              disabled={uploadingPhoto}
              onClick={() => fileInputRef.current?.click()}
              className="inline-flex min-h-[46px] min-w-[220px] items-center justify-center rounded-xl bg-primary text-sm font-semibold text-white shadow-sm select-none touch-manipulation transition-all duration-200 hover:bg-primary-hover focus-visible:ring-2 focus-visible:ring-focus active:scale-[0.98] disabled:pointer-events-none disabled:opacity-60 lg:hidden"
            >
              {uploadingPhoto ? 'Analizando imagen...' : 'Escoge de la galería'}
            </button>
            <p className="hidden text-sm font-medium text-muted lg:block">
              Arrastra una foto aquí o usa «Agregar foto» · JPG o PNG
            </p>
          </div>
        </>
      )}

      {reportStep === 'STEP_2_FORM' && photoData && (
        <form onSubmit={handleSubmitFinalReport} className="mx-auto w-full max-w-[560px] space-y-4 lg:col-span-2">
          <div className="overflow-hidden rounded-xl border border-line bg-sand shadow-xs">
            <div className="flex max-h-[min(70vh,640px)] items-center justify-center bg-sand">
              <img
                src={getImageUrl(photoData.photoUrl)}
                alt="Previsualización completa del reporte"
                className="block max-h-[min(70vh,640px)] w-full object-contain"
              />
            </div>
            <div className="flex items-center justify-between gap-3 bg-white p-3">
              <div className="text-xs">
                {continuedAnyway ? (
                  <span className="inline-flex rounded-md bg-warm px-2.5 py-1 font-semibold text-terracotta-deep">
                    Marcado «por verificar» (sin animal detectado)
                  </span>
                ) : (
                  <span className="inline-flex items-center gap-1 rounded-md bg-forest-soft px-2.5 py-1 font-semibold text-forest-deep tabular-nums">
                    Animal detectado ({photoData.detectedLabel} · {Math.round(photoData.confidence * 100)}%)
                  </span>
                )}
              </div>
              <button
                type="button"
                onClick={handleResetPhoto}
                className="inline-flex items-center gap-1 text-xs font-semibold text-forest hover:text-forest-deep select-none touch-manipulation transition-all duration-150 active:scale-[0.98]"
              >
                <RefreshCw className="w-3.5 h-3.5" aria-hidden="true" /> Cambiar foto
              </button>
            </div>
          </div>

          <div>
            <label className="mb-1.5 block text-sm font-medium text-muted">
              Descripción breve o referencia (opcional)
            </label>
            <textarea
              rows={3}
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="Ej: Perrito color café cerca de la parada del parque..."
              className="w-full rounded-xl border border-line bg-surface p-3 text-sm text-ink placeholder:text-muted/70 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-focus focus-visible:ring-offset-1"
            />
          </div>

          <div className="flex flex-col gap-2 sm:flex-row-reverse">
            <button
              type="submit"
              className="inline-flex min-h-[46px] flex-1 items-center justify-center rounded-xl bg-primary text-sm font-semibold text-white shadow-sm select-none touch-manipulation transition-all duration-200 hover:bg-primary-hover focus-visible:ring-2 focus-visible:ring-focus active:scale-[0.98]"
            >
              Enviar Reporte Ahora
            </button>
            <button
              type="button"
              onClick={handleResetPhoto}
              className="inline-flex min-h-[46px] flex-1 items-center justify-center rounded-xl border border-line bg-surface text-sm font-semibold text-ink shadow-sm select-none touch-manipulation transition-all duration-200 hover:bg-sand focus-visible:ring-2 focus-visible:ring-focus active:scale-[0.98]"
            >
              Regresar al inicio
            </button>
          </div>
        </form>
      )}

      {reportStep === 'STEP_3_DONE' && (
        <div className="space-y-4 py-6 text-center">
          <CheckCircle2 className="mx-auto h-14 w-14 text-forest" aria-hidden="true" />
          <h3 className="font-display text-lg font-semibold tracking-tight text-ink">¡Reporte registrado!</h3>
          <p className="mx-auto max-w-md text-sm text-muted">{reportMessage}</p>
          <button
            type="button"
            onClick={() => {
              setDescription('');
              handleResetPhoto();
            }}
            className="inline-flex items-center justify-center min-h-[44px] rounded-lg bg-forest hover:bg-forest-deep px-5 text-sm font-semibold text-white select-none touch-manipulation transition-all duration-150 active:scale-[0.98]"
          >
            Hacer otro reporte
          </button>
        </div>
      )}
    </div>

    {showNoAnimalModal && photoData && (
      <div className="fixed inset-0 z-50 flex items-center justify-center bg-forest-deep/60 p-4 backdrop-blur-sm">
        <div role="dialog" aria-modal="true" aria-labelledby="no-animal-title" className="w-full max-w-md space-y-4 rounded-2xl border border-line bg-surface p-5 shadow-lift sm:p-6">
          <div className="flex items-center gap-3 text-terracotta">
            <AlertTriangle className="h-8 w-8 shrink-0" aria-hidden="true" />
            <h3 id="no-animal-title" className="font-display text-lg font-semibold tracking-tight text-ink">
              La foto no parece mostrar un animal
            </h3>
          </div>

          <img
            src={getImageUrl(photoData.photoUrl)}
            alt="Previsualización completa del reporte"
            className="block max-h-[45vh] w-full rounded-xl bg-sand object-contain"
          />

          <p className="text-sm text-muted">
            Nuestro detector de IA analizó la imagen y no identificó un animal claro. Si continúas, el
            reporte quedará marcado como <strong className="font-semibold text-ink">«por verificar»</strong> para
            revisión de un rescatista.
          </p>

          <div className="flex flex-col gap-2.5 pt-1 sm:flex-row">
            <button
              type="button"
              onClick={handleResetPhoto}
              className="flex-1 inline-flex items-center justify-center min-h-[44px] rounded-lg bg-forest hover:bg-forest-deep px-4 text-sm font-semibold text-white select-none touch-manipulation transition-all duration-150 active:scale-[0.98]"
            >
              Cambiar foto
            </button>
            <button
              type="button"
              onClick={handleContinueAnyway}
              className="flex-1 inline-flex items-center justify-center min-h-[44px] rounded-lg border border-line bg-sand hover:bg-sand-deep px-4 text-sm font-semibold text-ink select-none touch-manipulation transition-all duration-150 active:scale-[0.98]"
            >
              Continuar de todos modos
            </button>
          </div>
        </div>
      </div>
    )}
  </>;
}

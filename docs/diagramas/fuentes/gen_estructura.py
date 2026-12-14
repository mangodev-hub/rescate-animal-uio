"""Figura: estructura modular del backend (hexagonal) y del cliente Flutter (Clean Architecture)."""
import sys

out = sys.argv[1]

# (nivel, nombre, tipo, etiqueta)  tipo: d=carpeta abierta, c=carpeta cerrada (nota), f=archivo
BACK = [
    (0, "apps/backend/src", "d", ""),
    (1, "domain", "d", "dom"),
    (2, "report.ts · reportLifecycle.ts", "f", ""),
    (2, "duplicates.ts · similarity.ts", "f", ""),
    (2, "trackingCode.ts · photo.ts · user.ts", "f", ""),
    (2, "systemConfig.ts · errors.ts", "f", ""),
    (1, "application", "d", "app"),
    (2, "ports", "d", ""),
    (3, "AnimalDetectionPort.ts", "f", ""),
    (3, "DuplicateDetectionPort.ts", "f", ""),
    (3, "GeocodingPort.ts", "f", ""),
    (3, "PhotoPorts.ts", "f", ""),
    (3, "ReportRepositoryPort.ts", "f", ""),
    (3, "SecurityPorts.ts", "f", ""),
    (3, "SystemConfigPort.ts", "f", ""),
    (3, "UserRepositoryPort.ts", "f", ""),
    (2, "use-cases", "d", ""),
    (3, "admin", "c", "6 casos de uso"),
    (3, "auth", "c", "3 casos de uso"),
    (3, "reports", "d", ""),
    (4, "UploadReportPhoto.ts", "f", ""),
    (4, "CheckDuplicates.ts", "f", ""),
    (4, "CreateReport.ts", "f", ""),
    (4, "ResolveSector.ts", "f", ""),
    (4, "TrackReport.ts", "f", ""),
    (4, "ListMyReports.ts", "f", ""),
    (4, "ClaimAnonymousReports.ts", "f", ""),
    (4, "CleanupOrphanPhotos.ts", "f", ""),
    (3, "rescuer", "c", "8 casos de uso"),
    (1, "infrastructure", "d", "inf"),
    (2, "adapters", "d", ""),
    (3, "SmartVisionAdapter.ts", "f", ""),
    (3, "NominatimGeocodingAdapter.ts", "f", ""),
    (3, "SupabaseJwtVerifier.ts", "f", ""),
    (3, "SupabaseAccountAdmin.ts", "f", ""),
    (3, "PhotoAdapters.ts", "f", ""),
    (3, "PrismaReportRepository.ts", "f", ""),
    (3, "PrismaUserRepository.ts", "f", ""),
    (3, "PrismaDuplicateDetectionAdapter.ts", "f", ""),
    (3, "PrismaPhotoUploadRepository.ts", "f", ""),
    (3, "PrismaSystemConfigAdapter.ts", "f", ""),
    (2, "http", "d", ""),
    (3, "middlewares", "d", ""),
    (4, "auth.middleware.ts", "f", ""),
    (3, "routes", "d", ""),
    (4, "auth · reports · rescuer .routes.ts", "f", ""),
    (3, "app.ts · errorHandler.ts", "f", ""),
    (3, "rateLimiters.ts · securityHeaders.ts", "f", ""),
    (2, "container.ts", "f", "composición"),
    (2, "config.ts", "f", ""),
    (1, "tests", "c", "api + adaptadores en memoria"),
    (1, "server.ts", "f", ""),
]

FRONT = [
    (0, "apps/flutter_app/lib", "d", ""),
    (1, "main.dart · app.dart", "f", ""),
    (1, "core", "d", "core"),
    (2, "di", "c", "injection_container.dart"),
    (2, "network", "c", "api_client · access_token"),
    (2, "error", "c", "exceptions · failures"),
    (2, "result · usecase", "c", "Result<T> · UseCase"),
    (2, "router", "c", "app_router (go_router)"),
    (2, "config · pwa", "c", "AppConfig · instalación"),
    (2, "domain · utils", "c", "enums · validadores"),
    (2, "theme · widgets", "c", "tema · mapa · mascota"),
    (1, "features", "d", ""),
    (2, "admin · auth · cases", "c", "misma estructura"),
    (2, "shell · tracking", "c", "misma estructura"),
    (2, "report", "d", ""),
    (3, "presentation", "d", "pre"),
    (4, "controllers", "d", ""),
    (5, "report_controller.dart", "f", ""),
    (4, "pages", "d", ""),
    (5, "report_page.dart", "f", ""),
    (4, "widgets", "d", ""),
    (5, "photo_step.dart", "f", ""),
    (5, "details_step.dart", "f", ""),
    (5, "location_map_page.dart", "f", ""),
    (5, "done_step.dart · report_dialogs.dart", "f", ""),
    (3, "domain", "d", "dom"),
    (4, "entities", "d", ""),
    (5, "report_draft.dart · report_location.dart", "f", ""),
    (5, "photo_analysis.dart · created_report.dart", "f", ""),
    (5, "duplicate_candidate.dart", "f", ""),
    (4, "repositories", "d", ""),
    (5, "report_repository.dart", "f", ""),
    (5, "location_repository.dart", "f", ""),
    (4, "services", "d", ""),
    (5, "photo_validator.dart", "f", ""),
    (5, "quito_sector_estimator.dart", "f", ""),
    (4, "usecases", "d", ""),
    (5, "analyze_report_photo.dart", "f", ""),
    (5, "detect_current_location.dart", "f", ""),
    (5, "resolve_sector.dart", "f", ""),
    (5, "find_possible_duplicates.dart", "f", ""),
    (5, "submit_report.dart", "f", ""),
    (3, "data", "d", "dat"),
    (4, "datasources", "d", ""),
    (5, "report_remote_data_source.dart", "f", ""),
    (5, "location_data_sources.dart", "f", ""),
    (4, "models", "d", ""),
    (5, "report_models.dart", "f", ""),
    (4, "repositories", "d", ""),
    (5, "report_repository_impl.dart", "f", ""),
    (5, "location_repository_impl.dart", "f", ""),
    (0, "apps/flutter_app/test", "d", ""),
    (1, "architecture_test.dart", "f", "valida las capas"),
]

TAGS = {
    "dom": ("Dominio", "t-dom"),
    "app": ("Aplicación · puertos + casos de uso", "t-pre"),
    "inf": ("Infraestructura · adaptadores", "t-dat"),
    "pre": ("Presentación", "t-pre"),
    "dat": ("Datos", "t-dat"),
    "core": ("transversal", "t-core"),
}

FOLDER = ('<svg viewBox="0 0 16 16" class="ic"><path d="M1.5 3.5h4.2l1.4 1.6h7.4v7.9H1.5z" '
          'fill="var(--folder)" stroke="var(--folder-s)" stroke-width="1"/></svg>')
FILE_TS = '<span class="fx ts">TS</span>'
FILE_DART = '<span class="fx dt">◆</span>'


def rows(items, lang):
    out = []
    for lvl, name, kind, tag in items:
        chev = "▾" if kind == "d" else ("▸" if kind == "c" else "")
        icon = FOLDER if kind in "dc" else (FILE_TS if lang == "ts" else FILE_DART)
        extra = ""
        if tag in TAGS:
            label, cls = TAGS[tag]
            extra = f'<span class="tag {cls}">{label}</span>'
        elif tag:
            extra = f'<span class="note">{tag}</span>'
        cls = "row" + (" dir" if kind in "dc" else "") + (" root" if lvl == 0 else "")
        guides = "".join('<span class="g"></span>' for _ in range(lvl))
        out.append(f'<div class="{cls}">{guides}<span class="chev">{chev}</span>{icon}'
                   f'<span class="nm">{name}</span>{extra}</div>')
    return "\n".join(out)


html = f"""<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8">
<title>Huellas UIO — Estructura modular del backend y del cliente</title>
<style>
:root {{
  color-scheme: light;
  --paper: oklch(98.5% 0.004 250); --panel: #fff; --rule: oklch(93% 0.007 255); --rule-2: oklch(83% 0.011 255);
  --ink: oklch(24% 0.020 258); --muted: oklch(56% 0.013 255); --guide: oklch(90% 0.008 255);
  --folder: oklch(85% 0.09 85); --folder-s: oklch(68% 0.11 75);
  --pre: oklch(58% 0.20 256); --dom: oklch(52% 0.17 300); --dat: oklch(50% 0.13 155); --core: oklch(50% 0.015 255);
  --bar: oklch(96% 0.006 255);
}}
[data-theme="dark"] {{
  color-scheme: dark;
  --paper: oklch(18% 0.012 255); --panel: oklch(21% 0.013 255); --rule: oklch(26% 0.013 255); --rule-2: oklch(38% 0.018 255);
  --ink: oklch(92% 0.008 255); --muted: oklch(66% 0.014 255); --guide: oklch(30% 0.013 255);
  --folder: oklch(72% 0.10 85); --folder-s: oklch(62% 0.11 75);
  --pre: oklch(72% 0.15 256); --dom: oklch(76% 0.12 300); --dat: oklch(74% 0.12 155); --core: oklch(72% 0.012 255);
  --bar: oklch(24% 0.014 255);
}}
@font-face {{ font-family:"Geist"; font-weight:100 900; src:url(data:font/woff2;base64,%%FONT_DISPLAY%%) format("woff2"); }}
@font-face {{ font-family:"JetBrains Mono"; font-weight:100 800; src:url(data:font/woff2;base64,%%FONT_JBM%%) format("woff2"); }}
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background: var(--paper); color: var(--ink); font-family: "Geist", system-ui, sans-serif; padding: 32px; }}
.canvas {{ display:grid; grid-template-columns: 540px 540px; gap: 24px; width: fit-content; padding: 24px;
  background: var(--paper); }}
.panel {{ background: var(--panel); border:1px solid var(--rule-2); border-radius: 10px; overflow:hidden; }}
.bar {{ display:flex; align-items:center; justify-content:space-between; padding: 12px 16px; background: var(--bar);
  border-bottom:1px solid var(--rule-2); }}
.bar h2 {{ font-size: 14px; font-weight: 700; }}
.bar span {{ font-family:"JetBrains Mono", monospace; font-size: 10px; letter-spacing:.04em; color: var(--muted); }}
.tree {{ padding: 10px 8px 14px; }}
.row {{ display:flex; align-items:center; height: 21px; font-family:"JetBrains Mono", monospace; font-size: 11.5px;
  white-space:nowrap; }}
.g {{ width: 16px; align-self: stretch; border-left: 1px solid var(--guide); margin-left: 7px; margin-right: -7px; }}
.chev {{ width: 14px; text-align:center; color: var(--muted); font-size: 10px; }}
.ic {{ width: 15px; height: 15px; margin-right: 6px; flex: none; }}
.fx {{ width: 15px; margin-right: 6px; text-align:center; font-size: 8px; font-weight: 800; flex: none; }}
.fx.ts {{ color: oklch(55% 0.15 250); }}
.fx.dt {{ color: oklch(60% 0.13 220); font-size: 9px; }}
.row.dir .nm {{ font-weight: 600; }}
.row.root .nm {{ font-weight: 700; }}
.tag {{ margin-left: 10px; font-family: "Geist", sans-serif; font-size: 10.5px; font-weight: 600; padding: 1px 7px;
  border-radius: 4px; border: 1px solid currentColor; }}
.t-pre {{ color: var(--pre); }} .t-dom {{ color: var(--dom); }} .t-dat {{ color: var(--dat); }} .t-core {{ color: var(--core); }}
.note {{ margin-left: 10px; font-size: 10px; color: var(--muted); }}
</style>
</head>
<body>
<div class="canvas">
  <div class="panel">
    <div class="bar"><h2>Backend · Arquitectura hexagonal</h2><span>Node.js · Express · TypeScript</span></div>
    <div class="tree">
{rows(BACK, "ts")}
    </div>
  </div>
  <div class="panel">
    <div class="bar"><h2>Cliente · Clean Architecture</h2><span>Flutter · Dart</span></div>
    <div class="tree">
{rows(FRONT, "dart")}
    </div>
  </div>
</div>
</body>
</html>
"""
open(out, "w", encoding="utf-8").write(html)
print("ok")

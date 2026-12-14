"""Genera docs/diagramas/modelo-datos.html (fuente) para build.py de stack-diagram."""
import sys

OUT = sys.argv[1]

# (nombre, tipo, clave)  clave: PK | FK | PK FK | UQ | ''
TABLES = {
    "auth_users": dict(title="auth.users", schema="auth · Supabase", x=40, y=50, w=280, ext=True, rows=[
        ("id", "uuid", "PK"), ("email", "text", ""), ("is_anonymous", "bool", ""),
    ]),
    "users": dict(title="users", schema="RF01 · perfil y rol", x=40, y=210, w=280, rows=[
        ("id", "uuid", "PK FK"), ("email", "text", "UQ"), ("name", "text", ""),
        ("role", "Role", ""), ("status", "AccountStatus", ""), ("phone", "text?", ""),
        ("coverage_zone", "text?", ""), ("auth_provider", "text", ""), ("is_anonymous", "bool", ""),
        ("email_confirmed_at", "timestamp?", ""), ("profile_completed", "bool", ""),
        ("created_at", "timestamp", ""), ("updated_at", "timestamp", ""),
    ]),
    "system_config": dict(title="system_config", schema="HU12 · parámetros", x=40, y=600, w=280, rows=[
        ("id", "text = 'default'", "PK"), ("duplicate_radius_meters", "int", ""),
        ("duplicate_window_minutes", "int", ""), ("duplicate_min_text_similarity", "float", ""),
        ("weight_severity", "float", ""), ("weight_age", "float", ""), ("weight_distance", "float", ""),
        ("updated_by_id", "uuid?", "FK"), ("updated_at", "timestamp", ""),
    ]),
    "reports": dict(title="reports", schema="RF02–RF08 · caso", x=480, y=50, w=300, rows=[
        ("id", "text", "PK"), ("tracking_code", "text(8–10)", "UQ"), ("photo_url", "text", "UQ"),
        ("is_animal_detected", "bool", ""), ("confidence_score", "float", ""),
        ("detected_label", "text?", ""), ("verification_status", "VerificationStatus", ""),
        ("discard_reason", "text?", ""), ("description", "text?", ""), ("status", "text", ""),
        ("latitude", "float?", ""), ("longitude", "float?", ""), ("sector", "text?", ""),
        ("location", "geography(Point)", ""), ("severity", "Severity?", ""),
        ("conditions", "text[]", ""), ("parent_report_id", "text?", "FK"),
        ("linked_reports_count", "int", ""), ("user_id", "uuid?", "FK"),
        ("assigned_to_id", "uuid?", "FK"), ("assigned_at", "timestamp?", ""),
        ("created_at", "timestamp", ""), ("updated_at", "timestamp", ""),
    ]),
    "report_notes": dict(title="report_notes", schema="RF08 · bitácora", x=930, y=50, w=280, rows=[
        ("id", "text", "PK"), ("report_id", "text", "FK"), ("author_id", "uuid?", "FK"),
        ("status", "text", ""), ("note", "text?", ""), ("created_at", "timestamp", ""),
    ]),
    "photo_uploads": dict(title="photo_uploads", schema="RF02/RF03 · foto + IA", x=930, y=270, w=280, rows=[
        ("id", "text", "PK"), ("photo_url", "text", "UQ"), ("storage_path", "text", ""),
        ("uploader_key", "text", ""), ("uploader_id", "uuid?", "FK"),
        ("is_animal_detected", "bool", ""), ("confidence", "float", ""),
        ("detected_label", "text", ""), ("created_at", "timestamp", ""),
        ("expires_at", "timestamp", ""), ("consumed_at", "timestamp?", ""),
        ("report_id", "text?", "FK"),
    ]),
    "dismissed": dict(title="dismissed_duplicate_pairs", schema="HU10", x=930, y=650, w=280, rows=[
        ("id", "text", "PK"), ("report_a_id", "text", "FK"), ("report_b_id", "text", "FK"),
        ("dismissed_by_id", "uuid?", "FK"), ("created_at", "timestamp", ""),
    ]),
}

# from (lado muchos, FK) -> to (lado uno, PK); lados L/R; via = carriles ortogonales
EDGES = [
    dict(f="users.id", fs="L", t="auth_users.id", ts="L", via=[("x", 20)], one=True, cls="n"),
    dict(f="reports.user_id", fs="L", t="users.id", ts="R", via=[("x", 380)], cls="e"),
    dict(f="reports.assigned_to_id", fs="L", t="users.id", ts="R", via=[("x", 400)], cls="e"),
    dict(f="reports.parent_report_id", fs="L", t="reports.id", ts="L", via=[("x", 455)], cls="n"),
    dict(f="system_config.updated_by_id", fs="R", t="users.id", ts="R", via=[("x", 350)], cls="n"),
    dict(f="report_notes.report_id", fs="L", t="reports.id", ts="R", via=[("x", 880)], cls="e"),
    dict(f="photo_uploads.report_id", fs="L", t="reports.id", ts="R", via=[("x", 860)], cls="e"),
    dict(f="dismissed.report_a_id", fs="L", t="reports.id", ts="R", via=[("x", 840)], cls="n"),
    dict(f="dismissed.report_b_id", fs="L", t="reports.id", ts="R", via=[("x", 820)], cls="n"),
    dict(f="report_notes.author_id", fs="R", t="users.id", ts="R", via=[("x", 1235), ("y", 22), ("x", 430)], cls="n"),
    dict(f="photo_uploads.uploader_id", fs="R", t="users.id", ts="R", via=[("x", 1250), ("y", 22), ("x", 430)], cls="n"),
    dict(f="dismissed.dismissed_by_id", fs="R", t="users.id", ts="R", via=[("x", 1265), ("y", 22), ("x", 430)], cls="n"),
]

ENUMS = [
    ("Role", ["CIUDADANO", "RESCATISTA", "FUNDACION", "ADMIN"]),
    ("AccountStatus", ["ACTIVO", "PENDIENTE_VERIFICACION"]),
    ("VerificationStatus", ["VERIFICADO", "POR_VERIFICAR", "DESCARTADO"]),
    ("Severity", ["ESTABLE", "NECESITA_AYUDA", "URGENTE"]),
    ("reports.status", ["REPORTADO", "EN_RUTA", "RESCATADO", "CERRADO", "CANCELADO", "DESCARTADO"]),
]

HEAD_H, ROW_H = 38, 22
W, H = 1290, 930


def table_html(key, t):
    rows = []
    for name, typ, k in t["rows"]:
        badges = "".join(f'<b class="k {x.lower()}">{x}</b>' for x in k.split())
        rows.append(f'<div class="r" data-k="{key}.{name}"><span class="kc">{badges}</span>'
                    f'<span class="cn">{name}</span><span class="ct">{typ}</span></div>')
    cls = "tbl ext" if t.get("ext") else "tbl"
    return (f'<div class="{cls}" style="left:{t["x"]}px;top:{t["y"]}px;width:{t["w"]}px">'
            f'<div class="th"><span class="tn">{t["title"]}</span><span class="ts">{t["schema"]}</span></div>'
            + "".join(rows) + "</div>")


def row_y(key):
    tk, field = key.split(".", 1)
    t = TABLES[tk]
    i = [r[0] for r in t["rows"]].index(field)
    return t["y"] + HEAD_H + i * ROW_H + ROW_H / 2 + 1


def side_x(key, s):
    t = TABLES[key.split(".", 1)[0]]
    return t["x"] - 1 if s == "L" else t["x"] + t["w"] + 1


def edge_svg(e):
    x, y = side_x(e["f"], e["fs"]), row_y(e["f"])
    pts = [(x, y)]
    for axis, v in e["via"]:
        x, y = pts[-1]
        pts.append((v, y) if axis == "x" else (x, v))
    ty = row_y(e["t"])
    pts.append((pts[-1][0], ty))
    pts.append((side_x(e["t"], e["ts"]), ty))
    d = "M" + " L".join(f"{px:g} {py:g}" for px, py in pts)
    start = "one" if e.get("one") else "many"
    out = f'<path class="{e["cls"]}" d="{d}" marker-start="url(#{start})" marker-end="url(#one)"/>'
    if "label" in e:
        txt, lx, ly = e["label"]
        out += f'<text class="el{" a" if e["cls"] == "e" else ""}" x="{lx}" y="{ly}">{txt}</text>'
    return out


enum_html = "".join(
    f'<div class="en"><span class="enn">{n}</span>' + "".join(f'<span class="ev">{v}</span>' for v in vs) + "</div>"
    for n, vs in ENUMS)

html = f"""<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Huellas UIO — Modelo de datos</title>
<style>
:root {{
  color-scheme: light;
  --color-paper:   oklch(98.5% 0.004 250);
  --color-paper-2: oklch(96.5% 0.005 252);
  --color-rule:    oklch(93% 0.007 255);
  --color-rule-2:  oklch(83% 0.011 255);
  --color-muted:   oklch(56% 0.013 255);
  --color-neutral: oklch(46% 0.015 255);
  --color-ink-2:   oklch(34% 0.018 257);
  --color-ink:     oklch(24% 0.020 258);
  --color-accent:  oklch(58% 0.20 256);
  --color-card:    #fff;
  --color-head:    oklch(96% 0.02 256);
  --color-ext:     oklch(96% 0.03 155);
  --color-ext-ink: oklch(45% 0.12 155);
  --color-pk:      oklch(62% 0.15 75);
  --color-fk:      oklch(58% 0.20 256);
  --color-uq:      oklch(55% 0.13 300);
  --font-display: "Geist", ui-sans-serif, system-ui, sans-serif;
  --font-mono: "JetBrains Mono", ui-monospace, "SF Mono", Menlo, monospace;
}}
[data-theme="dark"] {{
  color-scheme: dark;
  --color-paper:   oklch(18% 0.012 255);
  --color-paper-2: oklch(22% 0.014 255);
  --color-rule:    oklch(24% 0.013 255);
  --color-rule-2:  oklch(38% 0.018 255);
  --color-muted:   oklch(65% 0.014 255);
  --color-neutral: oklch(72% 0.012 255);
  --color-ink-2:   oklch(85% 0.010 255);
  --color-ink:     oklch(94% 0.008 255);
  --color-accent:  oklch(70% 0.16 256);
  --color-card:    oklch(22% 0.014 255);
  --color-head:    oklch(27% 0.04 256);
  --color-ext:     oklch(27% 0.04 155);
  --color-ext-ink: oklch(80% 0.11 155);
  --color-pk:      oklch(78% 0.13 75);
  --color-fk:      oklch(72% 0.15 256);
  --color-uq:      oklch(74% 0.12 300);
}}
@font-face {{ font-family:"Geist"; font-style:normal; font-weight:100 900;
  src:url(data:font/woff2;base64,%%FONT_DISPLAY%%) format("woff2"); }}
@font-face {{ font-family:"JetBrains Mono"; font-style:normal; font-weight:100 800;
  src:url(data:font/woff2;base64,%%FONT_JBM%%) format("woff2"); }}
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background: var(--color-paper); color: var(--color-ink); font-family: var(--font-display); padding: 40px 24px 64px; }}
.page {{ width: fit-content; max-width: 100%; margin: 0 auto; }}
.head {{ display:grid; grid-template-columns: 1fr auto; gap: 24px; align-items:end; padding-bottom: 16px;
  border-bottom: 1px solid var(--color-rule-2); margin-bottom: 24px; }}
.kicker {{ font-family: var(--font-mono); font-size: 11px; letter-spacing: .04em; color: var(--color-accent); margin-bottom: 8px; }}
h1 {{ font-weight: 700; font-size: 30px; line-height: 1.2; }}
.lede {{ max-width: 340px; font-size: 12px; line-height: 1.7; color: var(--color-neutral); }}
.scroller {{ overflow-x: auto; border: 1px solid var(--color-rule-2); border-radius: 10px; }}
.canvas {{ position: relative; width: {W}px; height: {H}px; background: var(--color-paper);
  background-image: linear-gradient(var(--color-rule) 1px, transparent 1px), linear-gradient(90deg, var(--color-rule) 1px, transparent 1px);
  background-size: 24px 24px; background-position: -1px -1px; }}
.tbl {{ position:absolute; background: var(--color-card); border:1px solid var(--color-rule-2); border-radius: 8px;
  overflow:hidden; box-shadow: 0 1px 2px oklch(24% 0.02 258 / .06); }}
.th {{ height:{HEAD_H}px; display:flex; align-items:center; justify-content:space-between; gap:8px; padding: 0 10px;
  background: var(--color-head); border-bottom:1px solid var(--color-rule-2); }}
.tbl.ext .th {{ background: var(--color-ext); }}
.tbl.ext {{ border-style: dashed; }}
.tn {{ font-weight:700; font-size:13.5px; }}
.tbl.ext .tn {{ color: var(--color-ext-ink); }}
.ts {{ font-family: var(--font-mono); font-size:9px; letter-spacing:.03em; color: var(--color-muted); white-space:nowrap; }}
.r {{ height:{ROW_H}px; display:grid; grid-template-columns: 46px 1fr auto; align-items:center; padding: 0 10px 0 6px;
  font-family: var(--font-mono); font-size:10.5px; border-top:1px solid var(--color-rule); }}
.r:first-of-type {{ border-top:none; }}
.cn {{ color: var(--color-ink); white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.ct {{ color: var(--color-muted); font-size:9.5px; padding-left:8px; white-space:nowrap; }}
.kc {{ display:flex; gap:2px; }}
.k {{ font-weight:700; font-size:8px; line-height:1; padding:2px 3px; border-radius:3px; border:1px solid currentColor; }}
.k.pk {{ color: var(--color-pk); }} .k.fk {{ color: var(--color-fk); }} .k.uq {{ color: var(--color-uq); }}
svg.edges {{ position:absolute; inset:0; width:{W}px; height:{H}px; pointer-events:none; }}
.e {{ stroke: var(--color-accent); stroke-width:1.5; fill:none; }}
.n {{ stroke: var(--color-neutral); stroke-width:1.3; fill:none; }}
.el {{ font-family: var(--font-mono); font-size:10px; letter-spacing:.04em; fill: var(--color-neutral);
  paint-order: stroke; stroke: var(--color-paper); stroke-width:4px; stroke-linejoin:round; }}
.el.a {{ fill: var(--color-accent); }}
.enums {{ position:absolute; left:480px; top:620px; width:320px; padding:12px 14px; border:1.5px dashed var(--color-rule-2);
  border-radius:8px; background: var(--color-paper-2); }}
.enums .eh {{ font-weight:600; font-size:12px; color: var(--color-neutral); margin-bottom:8px; }}
.en {{ display:flex; flex-wrap:wrap; gap:4px; align-items:center; margin-top:10px; }}
.enn {{ font-weight:600; font-size:11.5px; flex-basis:100%; margin-bottom:1px; }}
.ev {{ font-family: var(--font-mono); font-size:9px; letter-spacing:.03em; color: var(--color-ink-2);
  background: var(--color-card); border:1px solid var(--color-rule-2); border-radius:4px; padding:1px 5px; }}
.legend {{ display:flex; gap:24px; align-items:center; margin-top:16px; font-family: var(--font-mono); font-size:10px;
  letter-spacing:.04em; color: var(--color-muted); flex-wrap:wrap; }}
.legend .sw {{ display:inline-block; width:30px; vertical-align:middle; margin-right:6px; border-top:1.5px solid var(--color-accent); }}
.legend .sw.n {{ border-color: var(--color-neutral); }}
.legend .k {{ margin-right:4px; }}
.foot {{ margin-top: 40px; padding-top: 16px; border-top: 1px solid var(--color-rule-2); display:flex; justify-content:space-between;
  gap:16px; flex-wrap:wrap; font-family: var(--font-mono); font-size:10px; letter-spacing:.04em; color: var(--color-muted); }}
</style>
</head>
<body>
<div class="page">
  <header class="head">
    <div>
      <div class="kicker">huellas-uio / modelo de datos / 2026-12</div>
      <h1>Huellas UIO — Modelo de datos</h1>
    </div>
    <p class="lede">Esquema public de Supabase (PostgreSQL 16 + PostGIS), según supabase/migrations y prisma/schema.prisma.</p>
  </header>
  <div class="scroller">
  <div class="canvas">
    <svg class="edges" viewBox="0 0 {W} {H}" aria-hidden="true">
      <defs>
        <marker id="many" viewBox="0 0 14 14" refX="13" refY="7" markerWidth="14" markerHeight="14" markerUnits="userSpaceOnUse" orient="auto-start-reverse">
          <path d="M1 7 L13 1 M1 7 L13 13 M1 7 L13 7" fill="none" stroke="context-stroke" stroke-width="1.3"/>
        </marker>
        <marker id="one" viewBox="0 0 14 14" refX="13" refY="7" markerWidth="14" markerHeight="14" markerUnits="userSpaceOnUse" orient="auto-start-reverse">
          <path d="M5 1 V13 M9 1 V13" fill="none" stroke="context-stroke" stroke-width="1.3"/>
        </marker>
      </defs>
      {"".join(edge_svg(e) for e in EDGES)}
    </svg>
    {"".join(table_html(k, t) for k, t in TABLES.items())}
    <div class="enums"><div class="eh">Tipos enumerados y estados</div>{enum_html}</div>
  </div>
  </div>
  <div class="legend">
    <span><b class="k pk">PK</b>clave primaria</span>
    <span><b class="k fk">FK</b>clave foránea</span>
    <span><b class="k uq">UQ</b>único</span>
    <span><span class="sw"></span>relación del flujo de reporte</span>
    <span><span class="sw n"></span>otras relaciones (pata de gallo = muchos, ‖ = uno)</span>
  </div>
  <div class="foot">
    <span>Huellas UIO · reporte y rescate animal en Quito</span>
    <span>estilo: stack-diagram</span>
  </div>
</div>
</body>
</html>
"""
open(OUT, "w", encoding="utf-8").write(html)
print("ok", OUT)

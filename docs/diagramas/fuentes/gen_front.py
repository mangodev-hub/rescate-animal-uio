"""Genera la fuente del diagrama de arquitectura del frontend Flutter (stack-diagram)."""
import sys

base_src, out = sys.argv[1], sys.argv[2]
t = open(base_src, encoding="utf-8").read()
head = t[: t.index("<body>")]
W, H = 1120, 1190
head = head.replace("width: 1020px; height: 740px;", f"width: {W}px; height: {H}px;")
head = head.replace("width:1020px; height:740px;", f"width:{W}px; height:{H}px;")
head = head.replace("<title>Huellas UIO — Arquitectura del sistema</title>",
                    "<title>Huellas UIO — Arquitectura del frontend</title>")
head = head.replace(
    ".group.gx {",
    """.group.gp { border:1.5px solid oklch(60% 0.16 300 / .55); background: oklch(97% 0.015 300 / .5); }
.group.gp > .g-label { color: oklch(50% 0.16 300); }
[data-theme="dark"] .group.gp { border-color: oklch(70% 0.13 300 / .55); background: oklch(28% 0.04 300 / .35); }
[data-theme="dark"] .group.gp > .g-label { color: oklch(80% 0.11 300); }
.group.gx {""",
)
assert ".group.gp" in head and f"width: {W}px" in head


def node(cx, top, icon, name, role, tile=""):
    cls = "tile" + (" " + tile if tile else "")
    return f"""    <div class="node" style="left:{cx-66}px;top:{top}px">
      <div class="{cls}"><img src="%%ICON_{icon}%%" alt=""></div>
      <div class="name"><span>{name}</span></div><div class="role"><span>{role}</span></div>
    </div>"""


R1, R2, R3, R4, R5 = 120, 350, 580, 760, 1010
nodes = [
    node(140, R1, "router", "go_router", "rutas · deep links"),
    node(300, R1, "flutter", "Pages · Widgets", "material 3 · pwa"),
    node(460, R1, "ctrl", "Controllers", "ChangeNotifier"),
    node(780, R1, "map", "flutter_map", "mapa · latlong2"),
    node(300, R2, "entity", "Entidades", "dart puro"),
    node(460, R2, "usecase", "Casos de uso", "uno por archivo"),
    node(620, R2, "contract", "Repositorios", "contratos abstractos"),
    node(460, R3, "model", "Models", "json ↔ entidad"),
    node(620, R3, "repo", "RepositoryImpl", "excepción → Failure"),
    node(140, R4, "gps", "Location DS", "geolocator"),
    node(300, R4, "prefs", "Local DS", "shared_preferences"),
    node(460, R4, "supabase", "Supabase Auth DS", "supabase_flutter"),
    node(620, R4, "dart", "ApiClient", "http · remote DS"),
    node(140, R5, "locate", "GPS", "html5 geolocation"),
    node(300, R5, "storage", "Almacenamiento", "localStorage"),
    node(460, R5, "supabase", "Supabase Auth", "jwt · anónimo"),
    node(620, R5, "express", "API REST", "backend hexagonal"),
    node(780, R5, "openstreetmap", "OpenStreetMap", "teselas"),
    node(990, R1, "di", "get_it", "injection_container"),
    node(990, R2, "result", "Result · Failure", "errores tipados"),
    node(990, R3, "config", "AppConfig", "--dart-define"),
    node(990, R4, "pwa", "PWA", "instalación web"),
]

edges = """
      <path class="n" d="M174 150 H264" marker-end="url(#ar)"/>
      <path class="e" d="M334 150 H424" marker-end="url(#ar)"/>
      <text class="el a" x="379" y="142" text-anchor="middle">provider</text>
      <path class="n" d="M310 114 V92 H780 V114" marker-end="url(#ar)"/>
      <text class="el" x="545" y="86" text-anchor="middle">widgets de mapa</text>
      <path class="e" d="M460 226 V344" marker-end="url(#ar)"/>
      <text class="el a" x="470" y="252">invoca</text>
      <path class="e" d="M494 380 H584" marker-end="url(#ar)"/>
      <path class="n" d="M424 380 H334" marker-end="url(#ar)"/>
      <path class="n dash" d="M620 574 V456" marker-end="url(#ar)"/>
      <text class="el" x="630" y="548">implementa</text>
      <path class="n" d="M584 610 H494" marker-end="url(#ar)"/>
      <text class="el" x="539" y="602" text-anchor="middle">mapea</text>
      <path class="e" d="M620 686 V754" marker-end="url(#ar)"/>
      <path class="n" d="M600 686 V725 H460 V754" marker-end="url(#ar)"/>
      <path class="n" d="M600 686 V725 H300 V754" marker-end="url(#ar)"/>
      <path class="n" d="M600 686 V725 H140 V754" marker-end="url(#ar)"/>
      <path class="n" d="M494 790 H584" marker-end="url(#ar)"/>
      <text class="el" x="539" y="782" text-anchor="middle">token</text>
      <path class="n" d="M140 866 V1004" marker-end="url(#ar)"/>
      <path class="n" d="M300 866 V1004" marker-end="url(#ar)"/>
      <path class="n" d="M460 866 V1004" marker-end="url(#ar)"/>
      <text class="el" x="470" y="935">sesión</text>
      <path class="e" d="M620 866 V1004" marker-end="url(#ar)"/>
      <text class="el a" x="630" y="935">HTTPS · JWT</text>
      <path class="n" d="M780 226 V1004" marker-end="url(#ar)"/>
      <text class="el" x="790" y="640">teselas</text>
"""

body = f"""<body>
<div class="page">

  <header class="head">
    <div>
      <div class="kicker">huellas-uio / frontend / 2026-12</div>
      <h1>Huellas UIO — Arquitectura del frontend</h1>
    </div>
    <p class="lede">Flutter (web PWA, Android, iOS) con Clean Architecture. Cada feature (auth, report, tracking, cases, admin) repite estas tres capas.</p>
  </header>

  <div class="scroller">
  <div class="canvas">

    <div class="group gb" style="left:50px; top:60px; width:820px; height:210px;">
      <div class="g-label"><img src="%%ICON_flutter%%" alt="">Presentación</div>
    </div>
    <div class="group gp" style="left:50px; top:290px; width:820px; height:210px;">
      <div class="g-label"><img src="%%ICON_dart%%" alt="">Dominio · Dart puro</div>
    </div>
    <div class="group ga" style="left:50px; top:520px; width:820px; height:390px;">
      <div class="g-label">Datos</div>
    </div>
    <div class="group gx" style="left:50px; top:950px; width:820px; height:210px;">
      <div class="g-label">Externo</div>
    </div>
    <div class="group gx" style="left:900px; top:60px; width:180px; height:850px;">
      <div class="g-label">core (transversal)</div>
    </div>

    <svg class="edges" viewBox="0 0 {W} {H}" aria-hidden="true">
      <defs>
        <marker id="ar" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6.5" markerHeight="6.5" orient="auto-start-reverse">
          <path d="M0 0 L10 5 L0 10 z" fill="context-stroke"/>
        </marker>
      </defs>{edges}    </svg>

{chr(10).join(nodes)}

  </div>
  </div>

  <div class="legend">
    <span><span class="sw"></span>flujo de un caso de uso</span>
    <span><span class="sw n"></span>dependencia</span>
    <span><span class="sw n dash"></span>implementa contrato</span>
  </div>

  <div class="foot">
    <span>Huellas UIO · apps/flutter_app · Clean Architecture</span>
    <span>icons: svgl / devicon / Lucide / OpenStreetMap · made with <a href="https://github.com/caru-ini/stack-diagram" target="_blank" rel="noopener">stack-diagram</a></span>
  </div>

</div>
</body>
</html>
"""
open(out, "w", encoding="utf-8").write(head + body)
print("ok")

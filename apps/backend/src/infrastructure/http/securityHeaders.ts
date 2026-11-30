import type { RequestHandler } from "express";

/**
 * Cabeceras de seguridad para una API JSON (equivalente reducido de helmet, sin
 * dependencias). La API no sirve HTML, así que la CSP lo bloquea todo; las fotos
 * locales de desarrollo (`/uploads`) se pueden incrustar desde la app web
 * (otro origen), por eso `Cross-Origin-Resource-Policy: cross-origin`.
 */
export function securityHeaders(options: { hsts: boolean }): RequestHandler {
  return (_req, res, next) => {
    res.set({
      "Content-Security-Policy": "default-src 'none'; frame-ancestors 'none'; base-uri 'none'",
      "X-Content-Type-Options": "nosniff",
      "X-Frame-Options": "DENY",
      "Referrer-Policy": "no-referrer",
      "Cross-Origin-Opener-Policy": "same-origin",
      "Cross-Origin-Resource-Policy": "cross-origin",
      "Permissions-Policy": "camera=(), microphone=(), geolocation=(), payment=()",
      "X-DNS-Prefetch-Control": "off",
      "X-Permitted-Cross-Domain-Policies": "none",
    });
    // Solo en producción (HTTPS): obliga al navegador a usar siempre HTTPS.
    if (options.hsts) {
      res.set("Strict-Transport-Security", "max-age=31536000; includeSubDomains");
    }
    next();
  };
}

# Imagen de producción del backend (Azure Container Apps).
# Se construye desde la RAÍZ del repositorio, porque usa el pnpm-lock.yaml del monorepo:
#   docker build -f apps/backend/Dockerfile -t huellas-api .
# Guía: docs/DESPLIEGUE.md

# Debian (glibc) y no Alpine: onnxruntime-node, que ejecuta CLIP, necesita glibc.
FROM node:24-bookworm-slim

# Prisma necesita OpenSSL; ca-certificates para las conexiones TLS (Supabase, Nominatim).
RUN apt-get update \
  && apt-get install -y --no-install-recommends openssl ca-certificates \
  && rm -rf /var/lib/apt/lists/* \
  && corepack enable \
  && mkdir /app && chown node:node /app

ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0
USER node
WORKDIR /app

# Los pasos que descargan de internet montan el secreto opcional «extra_ca»: certificados
# raíz adicionales, por ejemplo el de un antivirus que analiza HTTPS (Kaspersky) o un proxy.
# deploy/azure.ps1 lo pasa con los de Windows; no queda en la imagen ni en la caché.
#   docker build --secret id=extra_ca,src=raices.pem ...

# 1) Dependencias (capa en caché mientras no cambie el lockfile).
#    En la misma capa se borran el almacén de pnpm (duplicaba ~1 GB) y los binarios de
#    onnxruntime que el contenedor no usa: otras plataformas y los proveedores de GPU
#    (CUDA/TensorRT). Así la imagen baja de ~3,6 GB a menos de la mitad.
COPY --chown=node:node pnpm-lock.yaml pnpm-workspace.yaml ./
COPY --chown=node:node apps/backend/package.json apps/backend/package.json
RUN --mount=type=secret,id=extra_ca,mode=0444 \
  if [ -f /run/secrets/extra_ca ]; then export NODE_EXTRA_CA_CERTS=/run/secrets/extra_ca; fi \
  && corepack prepare pnpm@11.20.0 --activate \
  && pnpm install --frozen-lockfile --filter backend \
  && rm -rf /home/node/.local/share/pnpm /home/node/.cache/pnpm \
  && cd node_modules/.pnpm/onnxruntime-node@*/node_modules/onnxruntime-node/bin/napi-v* \
  && find . -mindepth 2 -maxdepth 2 ! -path './linux/x64' -exec rm -rf {} + \
  && rm -f linux/x64/libonnxruntime_providers_cuda.so linux/x64/libonnxruntime_providers_tensorrt.so

# 2) Código y cliente de Prisma.
COPY --chown=node:node apps/backend/tsconfig.json apps/backend/tsconfig.json
COPY --chown=node:node apps/backend/prisma apps/backend/prisma
COPY --chown=node:node apps/backend/src apps/backend/src
WORKDIR /app/apps/backend
RUN --mount=type=secret,id=extra_ca,mode=0444 \
  if [ -f /run/secrets/extra_ca ]; then export NODE_EXTRA_CA_CERTS=/run/secrets/extra_ca; fi \
  && pnpm exec prisma generate

# 3) Modelo CLIP cuantizado dentro de la imagen: el contenedor arranca sin descargarlo.
ENV CLIP_DTYPE=q8
RUN --mount=type=secret,id=extra_ca,mode=0444 \
  if [ -f /run/secrets/extra_ca ]; then export NODE_EXTRA_CA_CERTS=/run/secrets/extra_ca; fi \
  && node -e "import('@huggingface/transformers').then(({ pipeline }) => pipeline('zero-shot-image-classification', 'Xenova/clip-vit-base-patch32', { dtype: process.env.CLIP_DTYPE })).then(() => console.log('Modelo CLIP descargado'))"

# Escucha en 8080 detrás del proxy de Container Apps: TRUST_PROXY=1 lee la IP real del cliente
# para los límites de peticiones. Los secretos (DATABASE_URL, SUPABASE_SECRET_KEY…)
# NO van en la imagen: se inyectan como secretos de Container Apps al desplegar.
ENV NODE_ENV=production \
    TRUST_PROXY=1 \
    PORT=8080
EXPOSE 8080

CMD ["node", "--import", "tsx", "src/server.ts"]

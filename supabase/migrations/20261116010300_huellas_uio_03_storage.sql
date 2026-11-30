-- Huellas UIO · Bucket de fotos de los reportes (RF02).
-- Público para lectura (la foto aparece en el seguimiento público, RF08). Solo el backend
-- sube y borra archivos, con la secret key; no hacen falta políticas en storage.objects.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('reportes', 'reportes', true, 8388608, array['image/jpeg', 'image/png'])
on conflict (id) do nothing;

import { useEffect, useState } from 'react';
import type { BeforeInstallPromptEvent } from '../types';

export function usePwaInstall() {
  const [deferredPrompt, setDeferredPrompt] = useState<BeforeInstallPromptEvent | null>(null);
  useEffect(() => {
    const handler = (event: Event) => {
      event.preventDefault();
      setDeferredPrompt(event as BeforeInstallPromptEvent);
    };
    window.addEventListener('beforeinstallprompt', handler);
    return () => window.removeEventListener('beforeinstallprompt', handler);
  }, []);
  const install = async () => {
    if (!deferredPrompt) {
      if (window.matchMedia('(display-mode: standalone)').matches) {
        window.alert('La aplicación ya está instalada en este dispositivo.');
      } else {
        window.alert('La instalación se habilitará cuando el navegador prepare la aplicación. También puedes usar “Agregar a pantalla de inicio” desde el menú del navegador.');
      }
      return;
    }
    deferredPrompt.prompt();
    await deferredPrompt.userChoice;
    setDeferredPrompt(null);
  };
  return { deferredPrompt, install };
}

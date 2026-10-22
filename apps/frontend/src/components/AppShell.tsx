import React, { useState, useEffect, useRef, useCallback } from 'react';
import {
  API_URL,
  compressImageForUpload,
  getErrorMessage,
  getSupportedImageMimeType,
  readResponse,
} from '../lib/api';
import { usePwaInstall } from '../hooks/usePwaInstall';
import type { AuthResponse, PhotoUploadResponse, ReportsResponse, ReportSummary, Tab, UserInfo } from '../types';
import ReportPage from './report/ReportPage';
import AuthPage from './auth/AuthPage';
import RescuerPage from './rescuer/RescuerPage';
import { BottomNav, Header } from './Navigation';



export default function App() {
  const [activeTab, setActiveTab] = useState<Tab>('REPORT');
  const [token, setToken] = useState<string | null>(localStorage.getItem('token'));
  const [user, setUser] = useState<UserInfo | null>(() => {
    const saved = localStorage.getItem('user');
    return saved ? JSON.parse(saved) : null;
  });

  const { install: handleInstallPWA } = usePwaInstall();

  const fileInputRef = useRef<HTMLInputElement | null>(null);
  const cameraInputRef = useRef<HTMLInputElement | null>(null);

  const [reportStep, setReportStep] = useState<'STEP_1_PHOTO' | 'STEP_2_FORM' | 'STEP_3_DONE'>('STEP_1_PHOTO');
  const [uploadingPhoto, setUploadingPhoto] = useState(false);
  const [photoData, setPhotoData] = useState<{
    photoUrl: string;
    isAnimalDetected: boolean;
    confidence: number;
    detectedLabel: string;
    warning: string | null;
  } | null>(null);
  const [showNoAnimalModal, setShowNoAnimalModal] = useState(false);
  const [continuedAnyway, setContinuedAnyway] = useState(false);
  const [description, setDescription] = useState('');
  const [reportMessage, setReportMessage] = useState<string | null>(null);
  const [reportError, setReportError] = useState<string | null>(null);

  const handleFileSelected = async (file?: File) => {
    if (!file) return;
    setReportError(null);

    const supportedMimeType = await getSupportedImageMimeType(file);
    if (!supportedMimeType) {
      setReportError('Formato no permitido. Solo se aceptan imágenes JPG y PNG (no videos ni otros archivos).');
      return;
    }

    setUploadingPhoto(true);
    try {
      let optimizedFile: File;
      try {
        optimizedFile = await compressImageForUpload(file);
      } catch {
        // Algunas cámaras entregan archivos que el navegador no puede rasterizar,
        // pero el backend sí puede leerlos como JPEG/PNG válidos.
        optimizedFile = new File([file], file.name || 'reporte.jpg', { type: supportedMimeType });
      }
      const formData = new FormData();
      formData.append('photo', optimizedFile);

      const res = await fetch(`${API_URL}/api/v1/reports/upload-photo`, {
        method: 'POST',
        body: formData,
      });
      const data = await readResponse<PhotoUploadResponse & { error?: string }>(res);

      if (!res.ok) throw new Error(data.error || 'Error al subir la imagen');

      setPhotoData(data);

      if (!data.isAnimalDetected) {
        setShowNoAnimalModal(true);
      } else {
        setContinuedAnyway(false);
        setReportStep('STEP_2_FORM');
      }
    } catch (err: unknown) {
      setReportError(getErrorMessage(err));
    } finally {
      setUploadingPhoto(false);
    }
  };

  const handleResetPhoto = () => {
    setPhotoData(null);
    setShowNoAnimalModal(false);
    setContinuedAnyway(false);
    setReportStep('STEP_1_PHOTO');
    if (fileInputRef.current) fileInputRef.current.value = '';
    if (cameraInputRef.current) cameraInputRef.current.value = '';
  };

  const handleContinueAnyway = () => {
    setShowNoAnimalModal(false);
    setContinuedAnyway(true);
    setReportStep('STEP_2_FORM');
  };

  const handleSubmitFinalReport = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!photoData) return;

    try {
      const res = await fetch(`${API_URL}/api/v1/reports`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          photoUrl: photoData.photoUrl,
          continuedAnyway,
          description,
        }),
      });
      const data = await readResponse<{ error?: string; message?: string }>(res);
      if (!res.ok) throw new Error(data.error || 'No se pudo enviar el reporte.');

      setReportMessage(data.message || 'Reporte enviado exitosamente.');
      setReportStep('STEP_3_DONE');
    } catch (err: unknown) {
      setReportError(getErrorMessage(err));
    }
  };

  const [authMode, setAuthMode] = useState<'LOGIN' | 'REGISTER' | 'FORGOT'>('LOGIN');
  const [authRole, setAuthRole] = useState<'CIUDADANO' | 'RESCATISTA' | 'FUNDACION'>('CIUDADANO');
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [phone, setPhone] = useState('');
  const [coverageZone, setCoverageZone] = useState('');
  const [rememberMe, setRememberMe] = useState(false);
  const [showPassword, setShowPassword] = useState(false);
  const [authFeedback, setAuthFeedback] = useState<{ type: 'ok' | 'err'; text: string } | null>(null);

  const saveSession = (jwtToken: string, userData: UserInfo, msg?: string) => {
    localStorage.setItem('token', jwtToken);
    localStorage.setItem('user', JSON.stringify(userData));
    setToken(jwtToken);
    setUser(userData);
    if (msg) setAuthFeedback({ type: 'ok', text: msg });
  };

  const handleLogout = () => {
    localStorage.removeItem('token');
    localStorage.removeItem('user');
    setToken(null);
    setUser(null);
    setAuthFeedback(null);
  };

  const handleAuthSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setAuthFeedback(null);

    try {
      if (authMode === 'FORGOT') {
        const res = await fetch(`${API_URL}/api/v1/auth/forgot-password`, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ email }),
        });
        const data = await readResponse<{ message?: string; error?: string }>(res);
        if (!res.ok) throw new Error(data.error || 'No se pudo procesar la solicitud.');
        setAuthFeedback({ type: 'ok', text: data.message || 'Solicitud procesada.' });
        return;
      }

      const endpoint =
        authMode === 'LOGIN' ? `${API_URL}/api/v1/auth/login` : `${API_URL}/api/v1/auth/register`;
      const bodyPayload =
        authMode === 'LOGIN'
          ? { email, password, rememberMe }
          : { email, password, name, role: authRole, phone, coverageZone };

      const res = await fetch(endpoint, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(bodyPayload),
      });
      const data = await readResponse<AuthResponse>(res);
      if (!res.ok) throw new Error(data.error || 'No se pudo iniciar sesión.');

      saveSession(data.token, data.user, data.message || 'Sesión iniciada correctamente.');
    } catch (err: unknown) {
      setAuthFeedback({ type: 'err', text: getErrorMessage(err) });
    }
  };

  const handleSocialLogin = async (provider: 'GOOGLE' | 'FACEBOOK') => {
    setAuthFeedback(null);
    try {
      const res = await fetch(`${API_URL}/api/v1/auth/social`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          provider,
          email: `usuario.${provider.toLowerCase()}@quito.ec`,
          name: `Usuario ${provider}`,
          role: authRole,
        }),
      });
      const data = await readResponse<AuthResponse>(res);
      if (!res.ok) throw new Error(data.error || 'No se pudo iniciar sesión con el proveedor.');
      saveSession(data.token, data.user, `Autenticado con ${provider} (JWT emitido)`);
    } catch (err: unknown) {
      setAuthFeedback({ type: 'err', text: getErrorMessage(err) });
    }
  };

  const [rescuerReports, setRescuerReports] = useState<ReportSummary[]>([]);
  const [filterPorVerificar, setFilterPorVerificar] = useState(true);
  const [rescuerError, setRescuerError] = useState<string | null>(null);

  const fetchRescuerReports = useCallback(async () => {
    if (!token) return;
    setRescuerError(null);
    try {
      const query = filterPorVerificar ? '?filter=POR_VERIFICAR' : '';
      const res = await fetch(`${API_URL}/api/v1/rescuer/reports${query}`, {
        headers: { Authorization: `Bearer ${token}` },
      });
      const data = await readResponse<ReportsResponse>(res);
      if (!res.ok) throw new Error(data.error || 'No se pudieron cargar los reportes.');
      setRescuerReports(data.reports);
    } catch (err: unknown) {
      setRescuerError(getErrorMessage(err));
      setRescuerReports([]);
    }
  }, [filterPorVerificar, token]);

  useEffect(() => {
    if (activeTab === 'RESCUER' && token) {
      const refresh = window.setTimeout(() => {
        void fetchRescuerReports();
      }, 0);
      return () => window.clearTimeout(refresh);
    }
  }, [activeTab, fetchRescuerReports, token]);

  const handleDiscardReport = async (id: string) => {
    try {
      const res = await fetch(`${API_URL}/api/v1/rescuer/reports/${id}/discard`, {
        method: 'PATCH',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${token}`,
        },
        body: JSON.stringify({ reason: 'no es un animal' }),
      });
      const data = await readResponse<{ error?: string }>(res);
      if (!res.ok) throw new Error(data.error || 'No se pudo descartar el reporte.');
      fetchRescuerReports();
    } catch (err: unknown) {
      alert(getErrorMessage(err));
    }
  };

  const reportProps = { reportError, reportStep, uploadingPhoto, cameraInputRef, fileInputRef, handleFileSelected, photoData, continuedAnyway, handleResetPhoto, description, setDescription, handleSubmitFinalReport, reportMessage, setShowNoAnimalModal, handleContinueAnyway, showNoAnimalModal };
  const authProps = { user, authMode, setAuthMode, authFeedback, setAuthFeedback, authRole, setAuthRole, name, setName, email, setEmail, password, setPassword, phone, setPhone, coverageZone, setCoverageZone, rememberMe, setRememberMe, showPassword, setShowPassword, handleLogout, handleAuthSubmit, handleSocialLogin };
  const rescuerProps = { token, filterPorVerificar, setFilterPorVerificar, rescuerError, rescuerReports, handleDiscardReport };

  return (
    <div className="flex min-h-screen flex-col bg-canvas text-ink">
      <Header
        activeTab={activeTab}
        setActiveTab={setActiveTab}
        handleInstallPWA={handleInstallPWA}
      />

      <main className="mx-auto w-full max-w-[1120px] flex-1 px-4 pb-24 pt-3 sm:px-6 lg:pb-10 lg:pt-5">
        {activeTab === 'REPORT' && <ReportPage {...reportProps} />}

        {activeTab === 'AUTH' && <AuthPage {...authProps} />}

        {activeTab === 'RESCUER' && <RescuerPage {...rescuerProps} />}
      </main>
      <BottomNav activeTab={activeTab} setActiveTab={setActiveTab} />
    </div>
  );
}
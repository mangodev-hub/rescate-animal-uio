export interface PhotoUploadResponse {
  photoUrl: string;
  isAnimalDetected: boolean;
  confidence: number;
  detectedLabel: string;
  warning: string | null;
}

export interface UserInfo {
  id: string;
  name: string;
  email: string;
  role: 'CIUDADANO' | 'RESCATISTA' | 'FUNDACION' | 'ADMIN';
  status: 'ACTIVO' | 'PENDIENTE_VERIFICACION';
  coverageZone?: string;
}

export interface AuthResponse {
  token: string;
  user: UserInfo;
  message?: string;
  error?: string;
}

export interface ReportSummary {
  id: string;
  photoUrl: string;
  detectedLabel?: string | null;
  confidenceScore?: number | null;
  verificationStatus: string;
  description?: string;
  discardReason?: string | null;
  createdAt: string;
}

export interface ReportsResponse {
  reports: ReportSummary[];
  error?: string;
}

export interface BeforeInstallPromptEvent extends Event {
  prompt: () => Promise<void>;
  userChoice: Promise<{ outcome: 'accepted' | 'dismissed' }>;
}

export type Tab = 'REPORT' | 'AUTH' | 'RESCUER';

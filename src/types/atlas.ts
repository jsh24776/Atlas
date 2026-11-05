export type ThemeMode = 'dark' | 'light';

export type ClientStatus = 'active' | 'on_hold' | 'archived';
export type ExperienceLevel = 'Beginner' | 'Intermediate' | 'Advanced' | 'Elite';

export interface WeightRecord {
  date: string;
  weightKg: number;
}

export interface BodyMeasurements {
  date: string;
  chestCm: number;
  waistCm: number;
  hipsCm: number;
  armsCm: number;
  bodyFatPct: number;
}

export interface Client {
  id: string;
  name: string;
  email: string;
  phone: string;
  status: ClientStatus;
  goal: string;
  experience: ExperienceLevel;
  avatarColor?: string;
  joinDate: string;
  weightHistory: WeightRecord[];
  measurements: BodyMeasurements[];
  stats: {
    attendanceRatePct: number;
    totalSessions: number;
    streakWeeks: number;
  };
  coachingNotes: string;
  restrictions?: string;
}

export type SessionStatus = 'upcoming' | 'in_progress' | 'completed' | 'cancelled' | 'no_show';

export interface Session {
  id: string;
  clientId: string;
  clientName: string;
  title: string;
  sessionType: string;
  date: string; // YYYY-MM-DD
  startTime: string; // "07:00"
  durationMin: number;
  status: SessionStatus;
  notes?: string;
  workoutId?: string;
  location?: string;
}

export type WorkoutFocus = 'Strength' | 'Hypertrophy' | 'Conditioning' | 'Mobility';

export interface ExerciseItem {
  id: string;
  name: string;
  sets: number;
  reps: string;
  load: string;
  restSec: number;
  notes?: string;
}

export interface WorkoutTemplate {
  id: string;
  title: string;
  focus: WorkoutFocus;
  estimatedDurationMin: number;
  targetRPE: number;
  description: string;
  exercises: ExerciseItem[];
}

export interface CoachProfile {
  name: string;
  title: string;
  certifications: string[];
  bio: string;
  email: string;
  phone: string;
  avatarUrl: string;
  activeClientsCount: number;
  careerSessions: number;
  averageRating: number;
}

export interface AppPreferences {
  bufferTimeMin: number;
  defaultSessionMin: number;
  notificationsEnabled: boolean;
  autoAttendanceReminder: boolean;
  workingHoursStart: string;
  workingHoursEnd: string;
}

export interface LiveWorkoutState {
  sessionId: string;
  clientId: string;
  clientName: string;
  workoutTitle: string;
  workoutType: string; // Push, Pull, Legs, Upper, Lower, Full Body, Cardio
  exercises: {
    id: string;
    name: string;
    muscleGroup: string;
    targetSets: number;
    targetReps: string;
    targetLoad: string;
    restSec: number;
    completedSets: number;
  }[];
  currentExerciseIndex: number;
  currentSetIndex: number;
  currentWeightKg: number;
  currentReps: number;
  startTimeMs: number;
  isRestActive: boolean;
  restSecondsRemaining: number;
  restTotalSeconds: number;
}

export interface CompletedWorkoutSummary {
  sessionId: string;
  clientId: string;
  clientName: string;
  workoutTitle: string;
  durationMinutes: number;
  exercisesCount: number;
  setsCompleted: number;
  totalVolumeKg: number;
  nextPendingSessionId?: string;
}


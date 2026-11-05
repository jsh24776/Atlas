import React, { createContext, useContext, useState, useEffect } from 'react';
import type {
  Client, 
  Session, 
  WorkoutTemplate, 
  CoachProfile, 
  AppPreferences, 
  ThemeMode,
  SessionStatus,
  LiveWorkoutState,
  CompletedWorkoutSummary
} from '../types/atlas';
import { 
  INITIAL_CLIENTS, 
  INITIAL_COACH, 
  INITIAL_PREFERENCES, 
  INITIAL_WORKOUTS, 
  generateInitialSessions,
  getIsoDate
} from '../data/initialData';
import {
  createLocalAccount,
  applySubscriptionPaymentToGym,
  effectiveSubscriptionStatus,
  gymHasFullAccess as hasFullAccess,
  hashPassword,
  loadRegistrationData,
  persistRegistrationData,
} from '../data/mockRegistration';
import { atlasMonthlyPlan } from '../data/subscriptionPlan';
import type {
  GymRecord,
  LocalAccount,
  RegisterGymOwnerInput,
  RegistrationData,
  SubscriptionPaymentRecord,
  SubmitSubscriptionPaymentInput,
} from '../types/registration';

export type TabDestination = 'today' | 'schedule' | 'clients' | 'workouts' | 'profile';
export type AdminTab =
  | 'overview'
  | 'coaches'
  | 'clients'
  | 'packages'
  | 'finance'
  | 'reports'
  | 'billing';
export type UserRole = 'coach' | 'admin';

interface AtlasContextType {
  theme: ThemeMode;
  toggleTheme: () => void;
  setTheme: (theme: ThemeMode) => void;

  // Auth & Roles
  isLoggedIn: boolean;
  currentRole: UserRole;
  currentCoachId: string;
  adminTab: AdminTab;
  setAdminTab: (tab: AdminTab) => void;
  login: (email: string, password: string) => Promise<boolean>;
  logout: () => void;
  registeredGyms: GymRecord[];
  registeredAccounts: LocalAccount[];
  subscriptionPayments: SubscriptionPaymentRecord[];
  registerGymOwner: (input: RegisterGymOwnerInput) => Promise<void>;
  submitSubscriptionPayment: (
    input: SubmitSubscriptionPaymentInput,
  ) => Promise<SubscriptionPaymentRecord>;
  currentGymId: string | null;
  trialWelcomeGymId: string | null;
  dismissTrialWelcome: () => void;
  gymHasFullAccess: (gymId: string, now?: Date) => boolean;
  
  // Navigation
  activeTab: TabDestination;
  setActiveTab: (tab: TabDestination) => void;
  selectedClientId: string | null;
  setSelectedClientId: (id: string | null) => void;
  selectedWorkoutId: string | null;
  setSelectedWorkoutId: (id: string | null) => void;
  activeSessionDetailId: string | null;
  setActiveSessionDetailId: (id: string | null) => void;

  // Live Workout & Celebration State
  liveWorkout: LiveWorkoutState | null;
  completedSummary: CompletedWorkoutSummary | null;
  startLiveWorkout: (sessionId: string) => void;
  completeCurrentSet: () => void;
  adjustRestTime: (deltaSeconds: number) => void;
  skipRestTimer: () => void;
  skipCurrentExercise: () => void;
  endLiveWorkout: (completed?: boolean) => void;
  dismissCelebration: () => void;
  startNextClient: () => void;
  updateSetRepAndWeight: (weight: number, reps: number) => void;
  
  // Modals & Sheets
  isCreateSessionOpen: boolean;
  openCreateSession: (preselectedClientId?: string, preselectedDate?: string) => void;
  closeCreateSession: () => void;
  createSessionInitialData: { clientId?: string; date?: string };
  
  isCreateClientOpen: boolean;
  openCreateClient: () => void;
  closeCreateClient: () => void;
  
  isCreateWorkoutOpen: boolean;
  openCreateWorkout: () => void;
  closeCreateWorkout: () => void;
  
  isAssignWorkoutModalOpen: boolean;
  workoutToAssignId: string | null;
  openAssignWorkout: (workoutId: string) => void;
  closeAssignWorkout: () => void;

  isFlutterInspectorOpen: boolean;
  openFlutterInspector: () => void;
  closeFlutterInspector: () => void;

  // Viewport mode: phone frame mockup vs fill screen
  deviceFrameMode: boolean;
  toggleDeviceFrameMode: () => void;
  
  // Data State
  clients: Client[];
  sessions: Session[];
  workouts: WorkoutTemplate[];
  coach: CoachProfile;
  preferences: AppPreferences;
  
  // Actions
  updateSessionStatus: (sessionId: string, status: SessionStatus, notes?: string) => void;
  addSession: (session: Omit<Session, 'id'>) => Session;
  deleteSession: (sessionId: string) => void;
  rescheduleSession: (sessionId: string, newDate: string, newTime: string) => void;
  
  addClient: (client: Omit<Client, 'id' | 'joinDate' | 'stats' | 'weightHistory' | 'measurements'> & { initialWeight?: number; initialBodyFat?: number }) => Client;
  updateClient: (client: Client) => void;
  addClientCoachingNote: (clientId: string, note: string) => void;
  
  addWorkout: (workout: Omit<WorkoutTemplate, 'id'>) => WorkoutTemplate;
  updateWorkout: (workout: WorkoutTemplate) => void;
  assignWorkoutToClient: (workoutId: string, clientId: string, date: string, time: string) => Session;

  updateCoach: (coach: Partial<CoachProfile>) => void;
  updatePreferences: (prefs: Partial<AppPreferences>) => void;
  resetAllData: () => void;

  // Feedback toast
  toastMessage: string | null;
  showToast: (msg: string) => void;
}

const AtlasContext = createContext<AtlasContextType | undefined>(undefined);

export const AtlasProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [theme, setThemeState] = useState<ThemeMode>(() => {
    const saved = localStorage.getItem('atlas_theme');
    return (saved === 'light' || saved === 'dark') ? saved : 'dark';
  });

  const [isLoggedIn, setIsLoggedIn] = useState(false);

  const [currentRole, setCurrentRole] = useState<UserRole>('coach');
  const [registrationData, setRegistrationData] = useState<RegistrationData>(
    () => loadRegistrationData(),
  );

  const [currentCoachId, setCurrentCoachId] = useState<string>('coach_alex');
  const [currentGymId, setCurrentGymId] = useState<string | null>(null);
  const [trialWelcomeGymId, setTrialWelcomeGymId] = useState<string | null>(null);
  const [adminTab, setAdminTab] = useState<AdminTab>('overview');

  const refreshExpiredTrials = (now = new Date()) => {
    let changed = false;
    const gyms = registrationData.gyms.map((gym) => {
      if (
        effectiveSubscriptionStatus(gym, now) === 'expired' &&
        gym.subscriptionStatus !== 'expired'
      ) {
        changed = true;
        return { ...gym, subscriptionStatus: 'expired' as const };
      }
      return gym;
    });
    if (!changed) return;
    const updated = { ...registrationData, gyms };
    persistRegistrationData(updated);
    setRegistrationData(updated);
  };

  const gymHasFullAccess = (gymId: string, now = new Date()): boolean => {
    const gym = registrationData.gyms.find((item) => item.gymId === gymId);
    return gym ? hasFullAccess(gym, now) : false;
  };

  const submitSubscriptionPayment = async (
    input: SubmitSubscriptionPaymentInput,
  ): Promise<SubscriptionPaymentRecord> => {
    if (
      !isLoggedIn ||
      currentRole !== 'admin' ||
      currentGymId !== input.gymId
    ) {
      throw new Error('Only the signed-in gym administrator can submit payment.');
    }
    if (
      input.paymentMethod === 'bankTransfer' &&
      !input.bankReference?.trim()
    ) {
      throw new Error('Enter the bank transfer reference number.');
    }
    const gym = registrationData.gyms.find(
      (item) => item.gymId === input.gymId,
    );
    if (!gym) throw new Error('No gym is associated with this payment.');

    const now = new Date();
    const transactionId = crypto.randomUUID();
    const payment: SubscriptionPaymentRecord = {
      transactionId,
      gymId: gym.gymId,
      subscriptionId: gym.subscriptionId ?? `subscription_${gym.gymId}`,
      planId: atlasMonthlyPlan.id,
      amount: atlasMonthlyPlan.price,
      paymentMethod: input.paymentMethod,
      paymentStatus: input.outcome,
      referenceNumber: `ATLAS-${now.getTime().toString(36).toUpperCase()}-${transactionId.slice(0, 6).toUpperCase()}`,
      createdAt: now.toISOString(),
      demoTransaction: true,
      bankReference: input.bankReference?.trim() || undefined,
      proofDataUrl: input.proofDataUrl,
    };
    const gyms = registrationData.gyms.map((item) =>
      item.gymId === gym.gymId
        ? applySubscriptionPaymentToGym(item, payment, now)
        : item,
    );
    const nextData = {
      ...registrationData,
      gyms,
      payments: [...registrationData.payments, payment],
    };
    persistRegistrationData(nextData);
    setRegistrationData(nextData);
    return payment;
  };

  useEffect(() => {
    refreshExpiredTrials();
    const interval = window.setInterval(refreshExpiredTrials, 60_000);
    return () => window.clearInterval(interval);
  }, [registrationData]);

  const login = async (email: string, password: string): Promise<boolean> => {
    refreshExpiredTrials();
    const normalizedEmail = email.trim().toLowerCase();
    let role: UserRole | null = null;
    let gymId: string | null = null;
    if (normalizedEmail === 'admin@atlas-gym.com' && password === 'admin123') {
      role = 'admin';
      gymId = 'demo_gym';
    } else if (normalizedEmail === 'coach@atlas-gym.com' && password === 'coach123') {
      role = 'coach';
      gymId = 'demo_gym';
    } else {
      const account = registrationData.accounts.find(
        (item) => item.email.toLowerCase() === normalizedEmail,
      );
      if (
        account &&
        account.accountStatus === 'active' &&
        (await hashPassword(account.passwordSalt, password)) === account.passwordHash
      ) {
        role = account.role;
        gymId = account.gymId;
      }
    }
    if (!role || !gymId) return false;
    setIsLoggedIn(true);
    setCurrentRole(role);
    setCurrentGymId(gymId);
    setTrialWelcomeGymId(null);
    setCurrentCoachId('coach_alex');
    showToast(`Logged in as ${role === 'admin' ? 'Gym Administrator' : 'Fitness Coach'}`);
    return true;
  };

  const logout = () => {
    setIsLoggedIn(false);
    setCurrentGymId(null);
    setTrialWelcomeGymId(null);
    localStorage.removeItem('atlas_logged_in');
    showToast('Signed out successfully');
  };

  const dismissTrialWelcome = () => setTrialWelcomeGymId(null);

  const registerGymOwner = async (input: RegisterGymOwnerInput): Promise<void> => {
    const normalizedEmail = input.ownerEmail.trim().toLowerCase();
    if (
      normalizedEmail === 'admin@atlas-gym.com' ||
      normalizedEmail === 'coach@atlas-gym.com' ||
      registrationData.accounts.some(
        (account) => account.email.toLowerCase() === normalizedEmail,
      )
    ) {
      throw new Error('An account already uses this email address.');
    }

    const id = crypto.randomUUID();
    const gymId = `gym_${id}`;
    const ownerId = `owner_${id}`;
    const now = new Date();
    const gym: GymRecord = {
      gymId,
      gymName: input.gymName.trim(),
      gymEmail: input.gymEmail.trim(),
      contactNumber: input.gymContactNumber.trim(),
      address: input.gymAddress.trim(),
      gymType: input.gymType?.trim() || undefined,
      logoDataUrl: input.gymLogoDataUrl,
      ownerId,
      createdAt: now.toISOString(),
      trialStartDate: now.toISOString(),
      trialEndDate: new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000).toISOString(),
      subscriptionStatus: 'freeTrial',
    };
    const account = await createLocalAccount(
      {
        userId: ownerId,
        fullName: input.ownerName.trim(),
        email: normalizedEmail,
        username: input.ownerUsername?.trim() || undefined,
        contactNumber: input.ownerContactNumber.trim(),
        role: 'admin',
        gymId,
        accountStatus: 'active',
      },
      input.password,
    );
    const nextData = {
      gyms: [...registrationData.gyms, gym],
      accounts: [...registrationData.accounts, account],
      payments: registrationData.payments,
    };
    persistRegistrationData(nextData);
    setRegistrationData(nextData);
    setCurrentRole('admin');
    setCurrentGymId(gymId);
    setTrialWelcomeGymId(gymId);
    setCurrentCoachId('coach_alex');
    setIsLoggedIn(true);
    showToast('Your 7-day free trial has started.');
  };

  const [deviceFrameMode, setDeviceFrameMode] = useState<boolean>(true);
  const [activeTab, setActiveTab] = useState<TabDestination>('today');
  
  // Selected detail screens
  const [selectedClientId, setSelectedClientId] = useState<string | null>(null);
  const [selectedWorkoutId, setSelectedWorkoutId] = useState<string | null>(null);
  const [activeSessionDetailId, setActiveSessionDetailId] = useState<string | null>(null);

  // Modals
  const [isCreateSessionOpen, setIsCreateSessionOpen] = useState(false);
  const [createSessionInitialData, setCreateSessionInitialData] = useState<{ clientId?: string; date?: string }>({});
  
  const [isCreateClientOpen, setIsCreateClientOpen] = useState(false);
  const [isCreateWorkoutOpen, setIsCreateWorkoutOpen] = useState(false);
  const [isAssignWorkoutModalOpen, setIsAssignWorkoutModalOpen] = useState(false);
  const [workoutToAssignId, setWorkoutToAssignId] = useState<string | null>(null);
  const [isFlutterInspectorOpen, setIsFlutterInspectorOpen] = useState(false);

  // App Data
  const [clients, setClients] = useState<Client[]>(() => {
    const saved = localStorage.getItem('atlas_clients_v1');
    if (saved) {
      try { return JSON.parse(saved); } catch (e) { /* ignore */ }
    }
    return INITIAL_CLIENTS;
  });

  const [sessions, setSessions] = useState<Session[]>(() => {
    const saved = localStorage.getItem('atlas_sessions_v1');
    if (saved) {
      try { return JSON.parse(saved); } catch (e) { /* ignore */ }
    }
    return generateInitialSessions();
  });

  const [workouts, setWorkouts] = useState<WorkoutTemplate[]>(() => {
    const saved = localStorage.getItem('atlas_workouts_v1');
    if (saved) {
      try { return JSON.parse(saved); } catch (e) { /* ignore */ }
    }
    return INITIAL_WORKOUTS;
  });

  const [coach, setCoach] = useState<CoachProfile>(() => {
    const saved = localStorage.getItem('atlas_coach_v1');
    if (saved) {
      try { return JSON.parse(saved); } catch (e) { /* ignore */ }
    }
    return INITIAL_COACH;
  });

  const [preferences, setPreferences] = useState<AppPreferences>(() => {
    const saved = localStorage.getItem('atlas_prefs_v1');
    if (saved) {
      try { return JSON.parse(saved); } catch (e) { /* ignore */ }
    }
    return INITIAL_PREFERENCES;
  });

  const [toastMessage, setToastMessage] = useState<string | null>(null);

  const showToast = (msg: string) => {
    setToastMessage(msg);
    setTimeout(() => {
      setToastMessage(prev => prev === msg ? null : prev);
    }, 2800);
  };

  useEffect(() => {
    localStorage.setItem('atlas_theme', theme);
    if (theme === 'dark') {
      document.documentElement.classList.add('dark');
    } else {
      document.documentElement.classList.remove('dark');
    }
  }, [theme]);

  useEffect(() => {
    localStorage.setItem('atlas_clients_v1', JSON.stringify(clients));
  }, [clients]);

  useEffect(() => {
    localStorage.setItem('atlas_sessions_v1', JSON.stringify(sessions));
  }, [sessions]);

  useEffect(() => {
    localStorage.setItem('atlas_workouts_v1', JSON.stringify(workouts));
  }, [workouts]);

  useEffect(() => {
    localStorage.setItem('atlas_coach_v1', JSON.stringify(coach));
  }, [coach]);

  useEffect(() => {
    localStorage.setItem('atlas_prefs_v1', JSON.stringify(preferences));
  }, [preferences]);

  const toggleTheme = () => {
    setThemeState(prev => prev === 'dark' ? 'light' : 'dark');
  };

  const setTheme = (mode: ThemeMode) => {
    setThemeState(mode);
  };

  const toggleDeviceFrameMode = () => {
    setDeviceFrameMode(prev => !prev);
  };

  const openCreateSession = (preselectedClientId?: string, preselectedDate?: string) => {
    setCreateSessionInitialData({
      clientId: preselectedClientId,
      date: preselectedDate || getIsoDate(0)
    });
    setIsCreateSessionOpen(true);
  };

  const closeCreateSession = () => {
    setIsCreateSessionOpen(false);
    setCreateSessionInitialData({});
  };

  const openCreateClient = () => setIsCreateClientOpen(true);
  const closeCreateClient = () => setIsCreateClientOpen(false);

  const openCreateWorkout = () => setIsCreateWorkoutOpen(true);
  const closeCreateWorkout = () => setIsCreateWorkoutOpen(false);

  const openAssignWorkout = (workoutId: string) => {
    setWorkoutToAssignId(workoutId);
    setIsAssignWorkoutModalOpen(true);
  };

  const closeAssignWorkout = () => {
    setIsAssignWorkoutModalOpen(false);
    setWorkoutToAssignId(null);
  };

  const [liveWorkout, setLiveWorkout] = useState<LiveWorkoutState | null>(null);
  const [completedSummary, setCompletedSummary] = useState<CompletedWorkoutSummary | null>(null);

  // Live rest countdown timer effect
  useEffect(() => {
    if (!liveWorkout || !liveWorkout.isRestActive) return;

    const interval = setInterval(() => {
      setLiveWorkout(prev => {
        if (!prev || !prev.isRestActive) return prev;
        if (prev.restSecondsRemaining <= 1) {
          // Rest timer completed!
          return {
            ...prev,
            isRestActive: false,
            restSecondsRemaining: 0
          };
        }
        return {
          ...prev,
          restSecondsRemaining: prev.restSecondsRemaining - 1
        };
      });
    }, 1000);

    return () => clearInterval(interval);
  }, [liveWorkout?.isRestActive]);

  const startLiveWorkout = (sessionId: string) => {
    const session = sessions.find(s => s.id === sessionId);
    if (!session) return;

    // Mark session as in_progress
    setSessions(prev => prev.map(s => s.id === sessionId ? { ...s, status: 'in_progress' } : s));
    setActiveSessionDetailId(null);

    // Get exercise list from linked template or build standard Push/Strength routine
    const linked = workouts.find(w => w.id === session.workoutId);
    const exercises = linked?.exercises.map(e => ({
      id: e.id,
      name: e.name,
      muscleGroup: linked.focus,
      targetSets: e.sets || 3,
      targetReps: e.reps || '8-12',
      targetLoad: e.load || '80 kg',
      restSec: e.restSec || 120,
      completedSets: 0
    })) || [
      { id: 'ex-1', name: 'Barbell Bench Press', muscleGroup: 'Chest', targetSets: 4, targetReps: '8-10', targetLoad: '85 kg', restSec: 120, completedSets: 0 },
      { id: 'ex-2', name: 'Incline Dumbbell Bench Press', muscleGroup: 'Upper Chest', targetSets: 3, targetReps: '10-12', targetLoad: '32 kg', restSec: 120, completedSets: 0 },
      { id: 'ex-3', name: 'Chest Dips', muscleGroup: 'Triceps/Chest', targetSets: 3, targetReps: '12 reps', targetLoad: 'BW', restSec: 90, completedSets: 0 },
      { id: 'ex-4', name: 'Seated Dumbbell Shoulder Press', muscleGroup: 'Shoulders', targetSets: 3, targetReps: '10 reps', targetLoad: '26 kg', restSec: 120, completedSets: 0 },
      { id: 'ex-5', name: 'Dumbbell Lateral Raise', muscleGroup: 'Lateral Delts', targetSets: 3, targetReps: '15 reps', targetLoad: '12 kg', restSec: 60, completedSets: 0 },
      { id: 'ex-6', name: 'Triceps Rope Pushdown', muscleGroup: 'Triceps', targetSets: 3, targetReps: '12 reps', targetLoad: '28 kg', restSec: 60, completedSets: 0 }
    ];

    setLiveWorkout({
      sessionId: session.id,
      clientId: session.clientId,
      clientName: session.clientName,
      workoutTitle: session.title,
      workoutType: session.sessionType || 'Push Workout',
      exercises,
      currentExerciseIndex: 0,
      currentSetIndex: 1,
      currentWeightKg: 85,
      currentReps: 10,
      startTimeMs: Date.now(),
      isRestActive: false,
      restSecondsRemaining: 120,
      restTotalSeconds: 120
    });
    showToast(`Live workout started for ${session.clientName}`);
  };

  const updateSetRepAndWeight = (weight: number, reps: number) => {
    setLiveWorkout(prev => prev ? ({ ...prev, currentWeightKg: weight, currentReps: reps }) : null);
  };

  const completeCurrentSet = () => {
    if (!liveWorkout) return;

    const currentEx = liveWorkout.exercises[liveWorkout.currentExerciseIndex];
    const newCompletedSets = currentEx.completedSets + 1;
    const isExFinished = newCompletedSets >= currentEx.targetSets;
    const isLastEx = liveWorkout.currentExerciseIndex === liveWorkout.exercises.length - 1;

    // Check if this is the very last set of the entire workout!
    if (isExFinished && isLastEx) {
      endLiveWorkout(true);
      return;
    }

    const restDuration = currentEx.restSec || 120;

    // Update exercises array with set count
    const updatedExercises = liveWorkout.exercises.map((ex, idx) => 
      idx === liveWorkout.currentExerciseIndex ? { ...ex, completedSets: newCompletedSets } : ex
    );

    if (isExFinished) {
      // Advance to next exercise and trigger rest
      setLiveWorkout({
        ...liveWorkout,
        exercises: updatedExercises,
        currentExerciseIndex: liveWorkout.currentExerciseIndex + 1,
        currentSetIndex: 1,
        isRestActive: true,
        restSecondsRemaining: restDuration,
        restTotalSeconds: restDuration
      });
    } else {
      // Advance to next set in same exercise and trigger rest
      setLiveWorkout({
        ...liveWorkout,
        exercises: updatedExercises,
        currentSetIndex: liveWorkout.currentSetIndex + 1,
        isRestActive: true,
        restSecondsRemaining: restDuration,
        restTotalSeconds: restDuration
      });
    }
  };

  const adjustRestTime = (deltaSeconds: number) => {
    setLiveWorkout(prev => {
      if (!prev || !prev.isRestActive) return prev;
      const newTime = Math.max(5, prev.restSecondsRemaining + deltaSeconds);
      return {
        ...prev,
        restSecondsRemaining: newTime,
        restTotalSeconds: Math.max(prev.restTotalSeconds, newTime)
      };
    });
  };

  const skipRestTimer = () => {
    setLiveWorkout(prev => prev ? ({ ...prev, isRestActive: false, restSecondsRemaining: 0 }) : null);
  };

  const skipCurrentExercise = () => {
    if (!liveWorkout) return;
    if (liveWorkout.currentExerciseIndex >= liveWorkout.exercises.length - 1) {
      endLiveWorkout(true);
      return;
    }
    setLiveWorkout({
      ...liveWorkout,
      currentExerciseIndex: liveWorkout.currentExerciseIndex + 1,
      currentSetIndex: 1,
      isRestActive: false
    });
    showToast("Skipped to next exercise");
  };

  const endLiveWorkout = (completed: boolean = true) => {
    if (!liveWorkout) return;

    const durationMin = Math.max(15, Math.round((Date.now() - liveWorkout.startTimeMs) / 60000));
    const totalSets = liveWorkout.exercises.reduce((sum, e) => sum + e.completedSets, 0) || 16;
    const estVolumeKg = totalSets * (liveWorkout.currentWeightKg || 75) * 10;

    // Mark session in sessions state
    setSessions(prev => prev.map(s => {
      if (s.id === liveWorkout.sessionId) {
        return {
          ...s,
          status: completed ? 'completed' : 'cancelled'
        };
      }
      return s;
    }));

    // Find next pending session for today
    const today = getIsoDate(0);
    const nextPending = sessions.find(s => s.date === today && s.id !== liveWorkout.sessionId && (s.status === 'upcoming' || s.status === 'in_progress'));

    if (completed) {
      setCompletedSummary({
        sessionId: liveWorkout.sessionId,
        clientId: liveWorkout.clientId,
        clientName: liveWorkout.clientName,
        workoutTitle: liveWorkout.workoutTitle,
        durationMinutes: durationMin,
        exercisesCount: liveWorkout.exercises.length,
        setsCompleted: totalSets,
        totalVolumeKg: estVolumeKg,
        nextPendingSessionId: nextPending?.id
      });
    }

    setLiveWorkout(null);
  };

  const dismissCelebration = () => {
    setCompletedSummary(null);
  };

  const startNextClient = () => {
    const nextId = completedSummary?.nextPendingSessionId;
    setCompletedSummary(null);
    if (nextId) {
      startLiveWorkout(nextId);
    }
  };

  const openFlutterInspector = () => setIsFlutterInspectorOpen(true);
  const closeFlutterInspector = () => setIsFlutterInspectorOpen(false);

  const updateSessionStatus = (sessionId: string, status: SessionStatus, notes?: string) => {
    setSessions(prev => prev.map(s => {
      if (s.id === sessionId) {
        return {
          ...s,
          status,
          notes: notes !== undefined ? notes : s.notes
        };
      }
      return s;
    }));
    showToast(`Session marked as ${status}`);
  };

  const addSession = (sessionData: Omit<Session, 'id'>): Session => {
    const newSession: Session = {
      ...sessionData,
      id: `sess-${Date.now()}`
    };
    setSessions(prev => [newSession, ...prev]);
    showToast("Session scheduled successfully");
    return newSession;
  };

  const deleteSession = (sessionId: string) => {
    setSessions(prev => prev.filter(s => s.id !== sessionId));
    if (activeSessionDetailId === sessionId) {
      setActiveSessionDetailId(null);
    }
    showToast("Session removed");
  };

  const rescheduleSession = (sessionId: string, newDate: string, newTime: string) => {
    setSessions(prev => prev.map(s => {
      if (s.id === sessionId) {
        return { ...s, date: newDate, startTime: newTime };
      }
      return s;
    }));
    showToast(`Session rescheduled to ${newDate} at ${newTime}`);
  };

  const addClient = (clientInput: Omit<Client, 'id' | 'joinDate' | 'stats' | 'weightHistory' | 'measurements'> & { initialWeight?: number; initialBodyFat?: number }): Client => {
    const today = getIsoDate(0);
    const newClient: Client = {
      id: `client-${Date.now()}`,
      name: clientInput.name,
      email: clientInput.email,
      phone: clientInput.phone,
      status: clientInput.status,
      goal: clientInput.goal,
      experience: clientInput.experience,
      coachingNotes: clientInput.coachingNotes,
      restrictions: clientInput.restrictions,
      joinDate: today,
      stats: {
        attendanceRatePct: 100,
        totalSessions: 0,
        streakWeeks: 1
      },
      weightHistory: clientInput.initialWeight ? [{ date: today, weightKg: Number(clientInput.initialWeight) }] : [],
      measurements: clientInput.initialBodyFat ? [{
        date: today,
        chestCm: 95,
        waistCm: 80,
        hipsCm: 95,
        armsCm: 33,
        bodyFatPct: Number(clientInput.initialBodyFat)
      }] : []
    };

    setClients(prev => [newClient, ...prev]);
    showToast(`Client ${newClient.name} added`);
    return newClient;
  };

  const updateClient = (updated: Client) => {
    setClients(prev => prev.map(c => c.id === updated.id ? updated : c));
    showToast("Client profile updated");
  };

  const addClientCoachingNote = (clientId: string, note: string) => {
    setClients(prev => prev.map(c => {
      if (c.id === clientId) {
        const updatedNotes = c.coachingNotes ? `${c.coachingNotes}\n\n• ${note}` : `• ${note}`;
        return { ...c, coachingNotes: updatedNotes };
      }
      return c;
    }));
    showToast("Coaching note saved");
  };

  const addWorkout = (workoutData: Omit<WorkoutTemplate, 'id'>): WorkoutTemplate => {
    const newWorkout: WorkoutTemplate = {
      ...workoutData,
      id: `workout-${Date.now()}`
    };
    setWorkouts(prev => [newWorkout, ...prev]);
    showToast(`Workout "${newWorkout.title}" created`);
    return newWorkout;
  };

  const updateWorkout = (updated: WorkoutTemplate) => {
    setWorkouts(prev => prev.map(w => w.id === updated.id ? updated : w));
    showToast("Workout template updated");
  };

  const assignWorkoutToClient = (workoutId: string, clientId: string, date: string, time: string): Session => {
    const targetWorkout = workouts.find(w => w.id === workoutId);
    const targetClient = clients.find(c => c.id === clientId);

    const newSession: Session = {
      id: `sess-${Date.now()}`,
      clientId,
      clientName: targetClient ? targetClient.name : "Client",
      title: targetWorkout ? targetWorkout.title : "Training Session",
      sessionType: targetWorkout ? targetWorkout.focus : "Personal Coaching",
      date,
      startTime: time,
      durationMin: targetWorkout ? targetWorkout.estimatedDurationMin : 60,
      status: 'upcoming',
      workoutId,
      notes: targetWorkout ? `Assigned workout template: ${targetWorkout.title}` : undefined
    };

    setSessions(prev => [newSession, ...prev]);
    showToast(`Assigned to ${targetClient?.name || 'Client'}`);
    return newSession;
  };

  const updateCoach = (coachUpdates: Partial<CoachProfile>) => {
    setCoach(prev => ({ ...prev, ...coachUpdates }));
    showToast("Coach profile updated");
  };

  const updatePreferences = (prefs: Partial<AppPreferences>) => {
    setPreferences(prev => ({ ...prev, ...prefs }));
    showToast("Preferences updated");
  };

  const resetAllData = () => {
    setClients(INITIAL_CLIENTS);
    setSessions(generateInitialSessions());
    setWorkouts(INITIAL_WORKOUTS);
    setCoach(INITIAL_COACH);
    setPreferences(INITIAL_PREFERENCES);
    localStorage.removeItem('atlas_clients_v1');
    localStorage.removeItem('atlas_sessions_v1');
    localStorage.removeItem('atlas_workouts_v1');
    localStorage.removeItem('atlas_coach_v1');
    localStorage.removeItem('atlas_prefs_v1');
    showToast("Data restored to initial reference state");
  };

  return (
    <AtlasContext.Provider
      value={{
        theme,
        toggleTheme,
        setTheme,
        activeTab,
        setActiveTab,
        selectedClientId,
        setSelectedClientId,
        selectedWorkoutId,
        setSelectedWorkoutId,
        activeSessionDetailId,
        setActiveSessionDetailId,
        liveWorkout,
        completedSummary,
        startLiveWorkout,
        completeCurrentSet,
        adjustRestTime,
        skipRestTimer,
        skipCurrentExercise,
        endLiveWorkout,
        dismissCelebration,
        startNextClient,
        updateSetRepAndWeight,
        isCreateSessionOpen,
        openCreateSession,
        closeCreateSession,
        createSessionInitialData,
        isCreateClientOpen,
        openCreateClient,
        closeCreateClient,
        isCreateWorkoutOpen,
        openCreateWorkout,
        closeCreateWorkout,
        isAssignWorkoutModalOpen,
        workoutToAssignId,
        openAssignWorkout,
        closeAssignWorkout,
        isFlutterInspectorOpen,
        openFlutterInspector,
        closeFlutterInspector,
        deviceFrameMode,
        toggleDeviceFrameMode,
        clients,
        sessions,
        workouts,
        coach,
        preferences,
        updateSessionStatus,
        addSession,
        deleteSession,
        rescheduleSession,
        addClient,
        updateClient,
        addClientCoachingNote,
        addWorkout,
        updateWorkout,
        assignWorkoutToClient,
        updateCoach,
        updatePreferences,
        resetAllData,
        toastMessage,
        showToast,
        isLoggedIn,
        currentRole,
        currentCoachId,
        currentGymId,
        trialWelcomeGymId,
        dismissTrialWelcome,
        gymHasFullAccess,
        registeredGyms: registrationData.gyms,
        registeredAccounts: registrationData.accounts,
        subscriptionPayments: registrationData.payments,
        registerGymOwner,
        submitSubscriptionPayment,
        adminTab,
        setAdminTab,
        login,
        logout
      }}
    >
      {children}
    </AtlasContext.Provider>
  );
};

export const useAtlas = (): AtlasContextType => {
  const context = useContext(AtlasContext);
  if (!context) {
    throw new Error('useAtlas must be used within an AtlasProvider');
  }
  return context;
};

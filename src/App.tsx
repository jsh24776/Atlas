import React, { useEffect, useState } from 'react';
import { AtlasProvider, useAtlas } from './context/AtlasContext';
import { MobileFrame } from './components/mobile/MobileFrame';
import { TodayScreen } from './components/screens/TodayScreen';
import { ScheduleScreen } from './components/screens/ScheduleScreen';
import { ClientsScreen } from './components/screens/ClientsScreen';
import { ClientDetailScreen } from './components/screens/ClientDetailScreen';
import { WorkoutsScreen } from './components/screens/WorkoutsScreen';
import { WorkoutDetailScreen } from './components/screens/WorkoutDetailScreen';
import { WorkoutEditorScreen } from './components/screens/WorkoutEditorScreen';
import { ProfileScreen } from './components/screens/ProfileScreen';
import { SessionDetailSheet } from './components/modals/SessionDetailSheet';
import { CreateSessionModal } from './components/modals/CreateSessionModal';
import { CreateClientModal } from './components/modals/CreateClientModal';
import { AssignWorkoutModal } from './components/modals/AssignWorkoutModal';
import { FlutterTokensModal } from './components/modals/FlutterTokensModal';
import { LiveWorkoutScreen } from './components/screens/LiveWorkoutScreen';
import { CongratulationScreen } from './components/screens/CongratulationScreen';
import { LoginScreen } from './components/screens/LoginScreen';
import { AdminDashboardScreen } from './components/screens/AdminDashboardScreen';
import { SubscriptionExpiredScreen } from './components/screens/SubscriptionScreens';
import { TrialWelcomeScreen } from './components/screens/TrialWelcomeScreen';

const AtlasAppContent: React.FC = () => {
  const { 
    isLoggedIn,
    currentRole,
    currentGymId,
    trialWelcomeGymId,
    registeredGyms,
    gymHasFullAccess,
    setAdminTab,
    logout,
    dismissTrialWelcome,
    activeTab, 
    selectedClientId, 
    selectedWorkoutId, 
    isCreateWorkoutOpen,
    liveWorkout,
    completedSummary 
  } = useAtlas();
  const [restrictedBilling, setRestrictedBilling] = useState(false);
  const currentGym = registeredGyms.find((gym) => gym.gymId === currentGymId);
  const hasFullAccess = currentGymId
    ? gymHasFullAccess(currentGymId)
    : false;

  useEffect(() => {
    setRestrictedBilling(false);
  }, [isLoggedIn, currentGymId]);

  // Route screen according to view hierarchy
  const renderCurrentView = () => {
    // 0. If logged out, render the Login Screen
    if (!isLoggedIn) {
      return <LoginScreen />;
    }

    if (trialWelcomeGymId) {
      const gym = registeredGyms.find((item) => item.gymId === trialWelcomeGymId);
      if (gym) {
        return (
          <TrialWelcomeScreen
            gym={gym}
            onStartUsingAtlas={dismissTrialWelcome}
          />
        );
      }
    }

    if (currentGymId && !hasFullAccess) {
      if (!currentGym) {
        return (
          <p role="alert" className="p-6 text-sm">
            Gym subscription data could not be found. Your saved gym data was not removed.
          </p>
        );
      }
      if (currentRole === 'admin' && restrictedBilling) {
        return (
          <AdminDashboardScreen
            billingOnly
            onExitRestrictedBilling={() => setRestrictedBilling(false)}
          />
        );
      }
      return (
        <SubscriptionExpiredScreen
          gym={currentGym}
          role={currentRole}
          onRenew={() => {
            setAdminTab('billing');
            setRestrictedBilling(true);
          }}
          onViewHistory={() => {
            setAdminTab('billing');
            setRestrictedBilling(true);
          }}
          onLogout={logout}
        />
      );
    }

    // 0b. If logged in as Gym Administrator, render Admin Dashboard
    if (currentRole === 'admin') {
      return <AdminDashboardScreen />;
    }

    // 0c. Full screen Live Workout Execution or Post-Workout Celebration
    if (liveWorkout) {
      return <LiveWorkoutScreen />;
    }
    if (completedSummary) {
      return <CongratulationScreen />;
    }

    // 1. Full screen workout editor
    if (isCreateWorkoutOpen) {
      return <WorkoutEditorScreen />;
    }

    // 2. Client Profile detail view
    if (selectedClientId) {
      return <ClientDetailScreen clientId={selectedClientId} />;
    }

    // 3. Workout Template detail view
    if (selectedWorkoutId) {
      return <WorkoutDetailScreen workoutId={selectedWorkoutId} />;
    }

    // 4. Primary Bottom Navigation Tabs
    switch (activeTab) {
      case 'today':
        return <TodayScreen />;
      case 'schedule':
        return <ScheduleScreen />;
      case 'clients':
        return <ClientsScreen />;
      case 'workouts':
        return <WorkoutsScreen />;
      case 'profile':
        return <ProfileScreen />;
      default:
        return <TodayScreen />;
    }
  };

  return (
    <MobileFrame>
      {renderCurrentView()}
      
      {/* Global Bottom Sheets & Modals */}
      {hasFullAccess && (
        <>
          <SessionDetailSheet />
          <CreateSessionModal />
          <CreateClientModal />
          <AssignWorkoutModal />
          <FlutterTokensModal />
        </>
      )}
    </MobileFrame>
  );
};

export default function App() {
  return (
    <AtlasProvider>
      <AtlasAppContent />
    </AtlasProvider>
  );
}

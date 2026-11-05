import React, { useState } from 'react';
import { 
  User, 
  Moon, 
  Sun, 
  Clock, 
  Bell, 
  Code2, 
  RotateCcw, 
  ChevronRight, 
  Award, 
  Mail, 
  Phone, 
  ShieldCheck, 
  ExternalLink,
  Sliders,
  Check,
  Camera,
  LogOut
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { EditCoachProfileModal } from '../modals/EditCoachProfileModal';

export const ProfileScreen: React.FC = () => {
  const { 
    coach, 
    theme, 
    toggleTheme, 
    preferences, 
    updatePreferences, 
    openFlutterInspector, 
    resetAllData,
    showToast,
    clients,
    sessions,
    logout
  } = useAtlas();

  const isDark = theme === 'dark';
  const [isEditingPreferences, setIsEditingPreferences] = useState(false);
  const [isEditProfileOpen, setIsEditProfileOpen] = useState(false);

  return (
    <div className="flex flex-col pb-24">
      {/* Top Header */}
      <section className="px-5 pt-4 pb-2 flex items-center justify-between">
        <div>
          <h1 className="text-xl font-bold tracking-tight">Coach Profile</h1>
          <p className="text-xs text-[#777777]">
            Professional dossier & coaching settings
          </p>
        </div>

        <button
          onClick={() => setIsEditProfileOpen(true)}
          className={`px-3 py-1.5 rounded-full text-xs font-bold uppercase tracking-wider border flex items-center gap-1.5 transition-transform active:scale-95 ${
            isDark
              ? 'bg-[#1C1C1E] border-[#2C2C2E] text-white hover:bg-[#252528]'
              : 'bg-white border-[#E5E5EA] text-black hover:bg-[#F2F2F7]'
          }`}
        >
          <Sliders className="w-3.5 h-3.5" />
          <span>Edit</span>
        </button>
      </section>

      {/* Coach Hero Card */}
      <section className="px-5 py-3">
        <div
          className={`p-4 rounded-2xl border ${
            isDark ? 'bg-[#111111] border-[#1F1F1F]' : 'bg-[#F7F7F5] border-[#E3E3E0]'
          }`}
        >
          <div className="flex items-center gap-3.5">
            {/* Coach Portrait */}
            <div 
              onClick={() => setIsEditProfileOpen(true)}
              className="relative w-16 h-16 rounded-full overflow-hidden shrink-0 border-2 border-white/20 cursor-pointer group active:scale-95 transition-transform"
              title="Click to edit profile & photo"
            >
              {coach.avatarUrl ? (
                <img
                  src={coach.avatarUrl}
                  alt={coach.name}
                  referrerPolicy="no-referrer"
                  className="w-full h-full object-cover grayscale contrast-125"
                />
              ) : (
                <div className="w-full h-full bg-[#222222] flex items-center justify-center font-bold text-lg font-mono text-white">
                  {coach.name.split(' ').map(n => n[0]).join('').slice(0, 2).toUpperCase() || 'AV'}
                </div>
              )}
              <div className="absolute inset-0 bg-black/40 opacity-0 group-hover:opacity-100 flex items-center justify-center transition-opacity">
                <Camera className="w-4 h-4 text-white" />
              </div>
            </div>

            <div className="min-w-0">
              <div className="flex items-center gap-1.5">
                <h2 className="text-base font-bold tracking-tight truncate">
                  {coach.name}
                </h2>
                <ShieldCheck className="w-4 h-4 text-white dark:text-white shrink-0" />
              </div>
              <p className="text-xs text-[#777777] font-medium truncate">
                {coach.title}
              </p>
              <div className="flex items-center gap-1.5 mt-1">
                <span className="text-[10px] font-mono px-1.5 py-0.5 rounded bg-black/10 dark:bg-white/10 text-current">
                  NSCA-CSCS
                </span>
                <span className="text-[10px] font-mono px-1.5 py-0.5 rounded bg-black/10 dark:bg-white/10 text-current">
                  USAW-L2
                </span>
              </div>
            </div>
          </div>

          <p className="text-xs text-[#777777] mt-3 leading-relaxed border-t border-current/10 pt-2.5">
            {coach.bio}
          </p>

          {/* Quick Metrics Strip */}
          <div className="grid grid-cols-3 gap-2 mt-3 pt-3 border-t border-current/10 text-center font-mono">
            <div>
              <span className="text-[9px] uppercase tracking-wider text-[#777777] block font-sans">
                Athletes
              </span>
              <span className="text-base font-bold">{clients.length}</span>
            </div>
            <div className="border-l border-current/10">
              <span className="text-[9px] uppercase tracking-wider text-[#777777] block font-sans">
                Sessions
              </span>
              <span className="text-base font-bold">{coach.careerSessions}+</span>
            </div>
            <div className="border-l border-current/10">
              <span className="text-[9px] uppercase tracking-wider text-[#777777] block font-sans">
                Coach Rating
              </span>
              <span className="text-base font-bold">{coach.averageRating}</span>
            </div>
          </div>
        </div>
      </section>

      {/* Settings Rows */}
      <section className="px-5 py-2 space-y-4">
        {/* Group: Application & Appearance */}
        <div>
          <h3 className="text-xs font-bold uppercase tracking-wider text-[#777777] mb-2 px-1">
            Application Preferences
          </h3>
          <div
            className={`rounded-xl border divide-y overflow-hidden ${
              isDark
                ? 'bg-[#111111] border-[#1F1F1F] divide-[#1C1C1C]'
                : 'bg-white border-[#E8E8E5] divide-[#EFEFED]'
            }`}
          >
            {/* Appearance / Theme Row */}
            <div
              onClick={toggleTheme}
              className="flex items-center justify-between p-3.5 cursor-pointer hover:bg-current/5 transition-colors"
            >
              <div className="flex items-center gap-3">
                <div className="w-8 h-8 rounded-lg bg-current/10 flex items-center justify-center shrink-0">
                  {isDark ? <Moon className="w-4 h-4" /> : <Sun className="w-4 h-4" />}
                </div>
                <div>
                  <h4 className="text-xs font-bold">Theme Appearance</h4>
                  <p className="text-[11px] text-[#777777]">
                    Current: {isDark ? 'Pure Dark Monochrome' : 'Clean Light Monochrome'}
                  </p>
                </div>
              </div>
              <span className="text-xs font-mono font-bold uppercase underline underline-offset-2">
                Toggle
              </span>
            </div>

            {/* Flutter Design Tokens Inspector Row */}
            <div
              onClick={openFlutterInspector}
              className="flex items-center justify-between p-3.5 cursor-pointer hover:bg-current/5 transition-colors"
            >
              <div className="flex items-center gap-3">
                <div className="w-8 h-8 rounded-lg bg-current/10 flex items-center justify-center shrink-0">
                  <Code2 className="w-4 h-4" />
                </div>
                <div>
                  <h4 className="text-xs font-bold">Flutter Design Tokens & Code</h4>
                  <p className="text-[11px] text-[#777777]">
                    Dart AppTheme, color palette & widget architecture
                  </p>
                </div>
              </div>
              <ChevronRight className="w-4 h-4 text-[#777777]" />
            </div>

            {/* Notifications Toggle Row */}
            <div
              onClick={() => updatePreferences({ notificationsEnabled: !preferences.notificationsEnabled })}
              className="flex items-center justify-between p-3.5 cursor-pointer hover:bg-current/5 transition-colors"
            >
              <div className="flex items-center gap-3">
                <div className="w-8 h-8 rounded-lg bg-current/10 flex items-center justify-center shrink-0">
                  <Bell className="w-4 h-4" />
                </div>
                <div>
                  <h4 className="text-xs font-bold">Session Reminders</h4>
                  <p className="text-[11px] text-[#777777]">
                    Alerts 30 mins before scheduled training
                  </p>
                </div>
              </div>
              <div
                className={`w-10 h-5 rounded-full transition-colors relative flex items-center px-0.5 ${
                  preferences.notificationsEnabled
                    ? isDark ? 'bg-white' : 'bg-black'
                    : 'bg-[#333333]'
                }`}
              >
                <div
                  className={`w-4 h-4 rounded-full transition-transform ${
                    preferences.notificationsEnabled
                      ? isDark ? 'translate-x-5 bg-black' : 'translate-x-5 bg-white'
                      : 'translate-x-0 bg-[#888888]'
                  }`}
                />
              </div>
            </div>
          </div>
        </div>

        {/* Group: Coaching Schedule Rules */}
        <div>
          <h3 className="text-xs font-bold uppercase tracking-wider text-[#777777] mb-2 px-1">
            Scheduling Constraints
          </h3>
          <div
            className={`rounded-xl border divide-y overflow-hidden ${
              isDark
                ? 'bg-[#111111] border-[#1F1F1F] divide-[#1C1C1C]'
                : 'bg-white border-[#E8E8E5] divide-[#EFEFED]'
            }`}
          >
            {/* Buffer Time */}
            <div className="flex items-center justify-between p-3.5">
              <div className="flex items-center gap-3">
                <div className="w-8 h-8 rounded-lg bg-current/10 flex items-center justify-center shrink-0">
                  <Clock className="w-4 h-4" />
                </div>
                <div>
                  <h4 className="text-xs font-bold">Buffer Between Sessions</h4>
                  <p className="text-[11px] text-[#777777]">
                    Transition and recovery window
                  </p>
                </div>
              </div>
              <div className="flex items-center gap-1">
                {[10, 15, 20].map(mins => (
                  <button
                    key={mins}
                    onClick={() => updatePreferences({ bufferTimeMin: mins })}
                    className={`px-2 py-1 text-[11px] font-mono rounded ${
                      preferences.bufferTimeMin === mins
                        ? isDark ? 'bg-white text-black font-bold' : 'bg-black text-white font-bold'
                        : 'text-[#777777] hover:text-white'
                    }`}
                  >
                    {mins}m
                  </button>
                ))}
              </div>
            </div>

            {/* Default Session Length */}
            <div className="flex items-center justify-between p-3.5">
              <div className="flex items-center gap-3">
                <div className="w-8 h-8 rounded-lg bg-current/10 flex items-center justify-center shrink-0">
                  <Sliders className="w-4 h-4" />
                </div>
                <div>
                  <h4 className="text-xs font-bold">Default Booking Duration</h4>
                  <p className="text-[11px] text-[#777777]">
                    Standard appointment length
                  </p>
                </div>
              </div>
              <div className="flex items-center gap-1">
                {[45, 60, 75].map(mins => (
                  <button
                    key={mins}
                    onClick={() => updatePreferences({ defaultSessionMin: mins })}
                    className={`px-2 py-1 text-[11px] font-mono rounded ${
                      preferences.defaultSessionMin === mins
                        ? isDark ? 'bg-white text-black font-bold' : 'bg-black text-white font-bold'
                        : 'text-[#777777] hover:text-white'
                    }`}
                  >
                    {mins}m
                  </button>
                ))}
              </div>
            </div>
          </div>
        </div>

        {/* Group: Data Management */}
        <div>
          <h3 className="text-xs font-bold uppercase tracking-wider text-[#777777] mb-2 px-1">
            System & Reference Data
          </h3>
          <div
            className={`rounded-xl border overflow-hidden ${
              isDark ? 'bg-[#111111] border-[#1F1F1F]' : 'bg-white border-[#E8E8E5]'
            }`}
          >
            <div
              onClick={resetAllData}
              className="flex items-center justify-between p-3.5 cursor-pointer hover:bg-current/5 transition-colors"
            >
              <div className="flex items-center gap-3">
                <div className="w-8 h-8 rounded-lg bg-current/10 flex items-center justify-center shrink-0">
                  <RotateCcw className="w-4 h-4 text-white" />
                </div>
                <div>
                  <h4 className="text-xs font-bold">Reset to Default Roster</h4>
                  <p className="text-[11px] text-[#777777]">
                    Restore initial coach schedule, clients and workouts
                  </p>
                </div>
              </div>
              <span className="text-xs text-[#777777] underline">Reset</span>
            </div>
          </div>
        </div>

        {/* Group: Account */}
        <div>
          <h3 className="text-xs font-bold uppercase tracking-wider text-[#777777] mb-2 px-1">Account</h3>
          <div
            className={`rounded-xl border divide-y overflow-hidden ${
              isDark ? 'bg-[#111111] border-[#1F1F1F] divide-[#1C1C1C]' : 'bg-white border-[#E8E8E5] divide-[#EFEFED]'
            }`}
          >
            {/* Sign Out */}
            <div
              onClick={logout}
              className="flex items-center justify-between p-3.5 cursor-pointer hover:bg-red-500/10 transition-colors"
            >
              <div className="flex items-center gap-3">
                <div className="w-8 h-8 rounded-lg bg-red-500/15 flex items-center justify-center shrink-0">
                  <LogOut className="w-4 h-4 text-red-500" />
                </div>
                <div>
                  <h4 className="text-xs font-bold text-red-500">Sign Out</h4>
                  <p className="text-[11px] text-[#777777]">
                    Return to role selection & login screen
                  </p>
                </div>
              </div>
              <ChevronRight className="w-4 h-4 text-red-500/50" />
            </div>
          </div>
        </div>

        {/* Brand Statement Footer */}
        <div className="text-center py-4 text-[#777777]">
          <p className="text-xs font-bold tracking-widest font-mono text-current">
            ATLAS
          </p>
          <p className="text-[11px] mt-0.5">
            Built for the work behind the results.
          </p>
          <p className="text-[10px] font-mono mt-1 opacity-75">
            Flutter Design Reference Prototype
          </p>
        </div>
      </section>

      {/* Edit Profile Modal Sheet */}
      <EditCoachProfileModal
        isOpen={isEditProfileOpen}
        onClose={() => setIsEditProfileOpen(false)}
      />
    </div>
  );
};

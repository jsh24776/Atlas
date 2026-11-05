import React, { useEffect, useState } from 'react';
import { 
  CheckCircle, 
  Clock, 
  Layers, 
  Dumbbell, 
  ChevronRight, 
  ArrowRight,
  Sparkles,
  Trophy
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';

export const CongratulationScreen: React.FC = () => {
  const { 
    completedSummary, 
    dismissCelebration, 
    startNextClient, 
    sessions, 
    theme,
    setActiveTab 
  } = useAtlas();

  const isDark = theme === 'dark';
  const [particles, setParticles] = useState<{ id: number; x: number; y: number; size: number; speed: number; opacity: number }[]>([]);

  // Monochrome confetti particles
  useEffect(() => {
    if (!completedSummary) return;
    const items = Array.from({ length: 30 }).map((_, i) => ({
      id: i,
      x: Math.random() * 100,
      y: -10 - Math.random() * 40,
      size: 4 + Math.random() * 6,
      speed: 1.5 + Math.random() * 2.5,
      opacity: 0.3 + Math.random() * 0.7
    }));
    setParticles(items);

    const interval = setInterval(() => {
      setParticles(prev => prev.map(p => ({
        ...p,
        y: p.y > 110 ? -10 : p.y + p.speed
      })));
    }, 30);

    return () => clearInterval(interval);
  }, [completedSummary]);

  if (!completedSummary) return null;

  // Check if all sessions for today are completed
  const today = new Date().toISOString().split('T')[0];
  const todaySessions = sessions.filter(s => s.date === today && s.status !== 'cancelled');
  const allTodayCompleted = todaySessions.length > 0 && todaySessions.every(s => s.status === 'completed');

  return (
    <div
      className={`absolute inset-0 z-50 flex flex-col justify-between p-6 select-none overflow-hidden animate-in zoom-in-95 duration-200 ${
        isDark ? 'bg-black text-white' : 'bg-white text-black'
      }`}
    >
      {/* Floating Monochrome Confetti */}
      <div className="absolute inset-0 pointer-events-none overflow-hidden">
        {particles.map(p => (
          <div
            key={p.id}
            style={{
              left: `${p.x}%`,
              top: `${p.y}%`,
              width: `${p.size}px`,
              height: `${p.size}px`,
              opacity: p.opacity,
              backgroundColor: isDark ? (p.id % 2 === 0 ? '#FFFFFF' : '#8E8E93') : (p.id % 2 === 0 ? '#000000' : '#8E8E93')
            }}
            className="absolute rounded-xs rotate-45 transition-all duration-75"
          />
        ))}
      </div>

      {/* Top Tag */}
      <div className="pt-4 text-center">
        <span className="text-[11px] font-mono uppercase tracking-widest text-[#8E8E93] px-3 py-1 rounded-full bg-current/5 border border-current/10">
          Session Completed
        </span>
      </div>

      {/* Center Celebration Content */}
      <div className="my-auto flex flex-col items-center text-center max-w-[340px] mx-auto z-10">
        {/* Animated Checkmark Circle */}
        <div className="w-20 h-20 rounded-full bg-[#30D158]/15 border-2 border-[#30D158] flex items-center justify-center text-[#30D158] mb-4 shadow-lg animate-in zoom-in-50 duration-300">
          <CheckCircle className="w-10 h-10 stroke-[2.5]" />
        </div>

        <h1 className="text-2xl sm:text-3xl font-extrabold tracking-tight">
          Great work, {completedSummary.clientName}!
        </h1>
        <p className="text-xs text-[#8E8E93] mt-1 font-mono">
          {completedSummary.workoutTitle}
        </p>

        {/* All done today celebration badge */}
        {allTodayCompleted && (
          <div className="mt-3 px-3.5 py-1.5 rounded-full bg-current/10 border border-current/15 flex items-center gap-1.5 text-xs font-bold text-white dark:text-white">
            <Trophy className="w-3.5 h-3.5 text-amber-400" />
            <span>All Done for Today! Every athlete completed.</span>
          </div>
        )}

        {/* Session Stats Breakdown Card */}
        <div
          className={`grid grid-cols-2 gap-2.5 w-full mt-6 p-4 rounded-3xl border text-center ${
            isDark ? 'bg-[#1C1C1E] border-[#2C2C2E]' : 'bg-[#F2F2F7] border-[#E5E5EA]'
          }`}
        >
          <div>
            <span className="text-[10px] uppercase font-mono text-[#8E8E93] block">Duration</span>
            <span className="text-lg font-bold font-mono tabular-nums mt-0.5 block">
              {completedSummary.durationMinutes} min
            </span>
          </div>

          <div>
            <span className="text-[10px] uppercase font-mono text-[#8E8E93] block">Exercises</span>
            <span className="text-lg font-bold font-mono tabular-nums mt-0.5 block">
              {completedSummary.exercisesCount}
            </span>
          </div>

          <div className="border-t border-current/10 pt-2.5">
            <span className="text-[10px] uppercase font-mono text-[#8E8E93] block">Total Sets</span>
            <span className="text-lg font-bold font-mono tabular-nums mt-0.5 block">
              {completedSummary.setsCompleted}
            </span>
          </div>

          <div className="border-t border-current/10 pt-2.5">
            <span className="text-[10px] uppercase font-mono text-[#8E8E93] block">Total Volume</span>
            <span className="text-lg font-bold font-mono tabular-nums mt-0.5 block">
              {completedSummary.totalVolumeKg.toLocaleString()} kg
            </span>
          </div>
        </div>
      </div>

      {/* Bottom Action Buttons */}
      <div className="pb-4 space-y-2.5 z-10">
        {/* Next Client Button if another session is pending */}
        {completedSummary.nextPendingSessionId ? (
          <button
            onClick={startNextClient}
            className={`w-full h-14 rounded-full font-bold text-sm tracking-wide uppercase flex items-center justify-center gap-2 shadow-xl active:scale-[0.98] transition-transform ${
              isDark ? 'bg-white text-black' : 'bg-black text-white'
            }`}
          >
            <span>Next Client</span>
            <ArrowRight className="w-4 h-4 stroke-[2.5]" />
          </button>
        ) : null}

        {/* Back to Today Button */}
        <button
          onClick={() => {
            dismissCelebration();
            setActiveTab('today');
          }}
          className={`w-full h-12 rounded-full font-semibold text-xs border tracking-wider uppercase flex items-center justify-center transition-colors ${
            isDark
              ? 'bg-[#1C1C1E] border-[#2C2C2E] text-white hover:bg-[#252528]'
              : 'bg-[#F2F2F7] border-[#E5E5EA] text-black hover:bg-[#EAEAEA]'
          }`}
        >
          Back to Today
        </button>
      </div>
    </div>
  );
};

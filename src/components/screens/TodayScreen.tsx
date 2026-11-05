import React, { useState, useMemo } from 'react';
import { 
  Plus, 
  CalendarPlus, 
  Dumbbell, 
  UserPlus, 
  CheckCircle2, 
  Clock, 
  Play, 
  ChevronRight,
  TrendingUp,
  Sparkles,
  Trophy
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { getIsoDate } from '../../data/initialData';
import { Session } from '../../types/atlas';

export const TodayScreen: React.FC = () => {
  const { 
    sessions, 
    clients, 
    coach, 
    theme, 
    setActiveSessionDetailId, 
    openCreateSession, 
    openCreateClient, 
    openCreateWorkout,
    setSelectedClientId,
    startLiveWorkout,
    setActiveTab
  } = useAtlas();

  const isDark = theme === 'dark';
  const todayIso = getIsoDate(0);

  const [selectedDayIso, setSelectedDayIso] = useState<string>(todayIso);

  // Generate 7-day week strip (M T W T F S S)
  const weekStrip = useMemo(() => {
    const list = [];
    const today = new Date();
    // Start from Monday of current week
    const currentDayOfWeek = today.getDay(); // 0 is Sun
    const distanceToMonday = (currentDayOfWeek + 6) % 7;
    const monday = new Date(today);
    monday.setDate(today.getDate() - distanceToMonday);

    for (let i = 0; i < 7; i++) {
      const d = new Date(monday);
      d.setDate(monday.getDate() + i);
      const iso = d.toISOString().split('T')[0];
      const weekdayLetter = ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i];
      const dayNum = d.getDate();
      const hasSessions = sessions.some(s => s.date === iso && s.status !== 'cancelled');

      list.push({
        iso,
        weekdayLetter,
        dayNum,
        hasSessions,
        isToday: iso === todayIso
      });
    }
    return list;
  }, [sessions, todayIso]);

  // Filter sessions for the selected day in week strip
  const activeDaySessions = useMemo(() => {
    return sessions
      .filter(s => s.date === selectedDayIso)
      .sort((a, b) => a.startTime.localeCompare(b.startTime));
  }, [sessions, selectedDayIso]);

  const scheduledCount = activeDaySessions.length;
  const completedCount = activeDaySessions.filter(s => s.status === 'completed').length;
  const progressRatio = scheduledCount > 0 ? (completedCount / scheduledCount) * 100 : 0;
  const allCompletedToday = scheduledCount > 0 && completedCount === scheduledCount;

  // Up next pending or in progress session
  const upNextSession = activeDaySessions.find(
    s => s.status === 'upcoming' || s.status === 'in_progress'
  );

  const formattedDate = new Date().toLocaleDateString('en-US', {
    weekday: 'long',
    month: 'short',
    day: 'numeric'
  });

  return (
    <div className="flex flex-col pb-24">
      {/* Top Header: Large Title "Today" */}
      <section className="px-5 pt-4 pb-1">
        <span className="text-xs font-semibold uppercase tracking-wider text-[#8E8E93]">
          {formattedDate}
        </span>
        <h1 className="text-3xl font-extrabold tracking-tight mt-0.5">
          Today
        </h1>
        <p className="text-xs text-[#8E8E93] mt-0.5">
          Good morning, {coach.name.split(' ')[0]}.
        </p>
      </section>

      {/* Week Strip (M T W T F S S) */}
      <section className="px-5 py-3">
        <div
          className={`grid grid-cols-7 rounded-2xl p-2 border ${
            isDark ? 'bg-[#1C1C1E] border-[#2C2C2E]' : 'bg-[#F2F2F7] border-[#E5E5EA]'
          }`}
        >
          {weekStrip.map(day => {
            const isSelected = day.iso === selectedDayIso;

            return (
              <button
                key={day.iso}
                onClick={() => setSelectedDayIso(day.iso)}
                className={`flex flex-col items-center justify-center py-1.5 rounded-xl transition-all active:scale-95 ${
                  isSelected
                    ? isDark
                      ? 'bg-white text-black font-extrabold shadow-sm'
                      : 'bg-black text-white font-extrabold shadow-sm'
                    : isDark
                      ? 'text-[#8E8E93] hover:text-white'
                      : 'text-[#8E8E93] hover:text-black'
                }`}
              >
                <span className="text-[10px] uppercase font-bold">{day.weekdayLetter}</span>
                <span className="text-xs font-mono font-bold mt-0.5 tabular-nums">
                  {day.dayNum}
                </span>
                {/* Session dot indicator */}
                <div className="h-1 flex items-center justify-center mt-1">
                  {day.hasSessions ? (
                    <div
                      className={`w-1 h-1 rounded-full ${
                        isSelected
                          ? isDark ? 'bg-black' : 'bg-white'
                          : isDark ? 'bg-white/80' : 'bg-black/80'
                      }`}
                    />
                  ) : (
                    <div className="w-1 h-1" />
                  )}
                </div>
              </button>
            );
          })}
        </div>
      </section>

      {/* Daily Progress Bar */}
      <section className="px-5 py-1">
        <div
          className={`p-3.5 rounded-2xl border ${
            isDark ? 'bg-[#1C1C1E] border-[#2C2C2E]' : 'bg-white border-[#E5E5EA]'
          }`}
        >
          <div className="flex items-center justify-between text-xs font-bold mb-2">
            <span className="text-[#8E8E93]">Daily Target</span>
            <span className="font-mono">
              {completedCount} of {scheduledCount} sessions completed
            </span>
          </div>
          <div className="w-full h-2 rounded-full bg-current/10 overflow-hidden">
            <div
              style={{ width: `${progressRatio}%` }}
              className={`h-full transition-all duration-500 rounded-full ${
                allCompletedToday ? 'bg-[#30D158]' : isDark ? 'bg-white' : 'bg-black'
              }`}
            />
          </div>
        </div>
      </section>

      {/* Hero "UP NEXT" Card */}
      {upNextSession && (
        <section className="px-5 pt-3">
          <div className="p-4 rounded-3xl bg-black text-white border border-white/15 shadow-2xl relative overflow-hidden">
            <div className="flex items-center justify-between mb-2">
              <span className="text-[10px] font-mono uppercase tracking-widest text-[#8E8E93] bg-white/10 px-2 py-0.5 rounded-full">
                Up Next · {upNextSession.startTime}
              </span>
              <span className="text-xs font-mono text-[#8E8E93]">
                {upNextSession.durationMin} min
              </span>
            </div>

            <div className="my-2">
              <h2 className="text-xl font-bold tracking-tight">
                {upNextSession.clientName}
              </h2>
              <p className="text-xs text-[#8E8E93] mt-0.5 truncate">
                {upNextSession.title} · {upNextSession.sessionType}
              </p>
            </div>

            <div className="mt-4 pt-3 border-t border-white/10 flex items-center justify-between">
              <span className="text-xs font-mono text-[#8E8E93]">
                {upNextSession.location || 'Coaching Bay 1'}
              </span>

              {/* Start Session White Pill Button */}
              <button
                onClick={() => startLiveWorkout(upNextSession.id)}
                className="px-4 py-2 rounded-full bg-white text-black font-bold text-xs uppercase tracking-wider flex items-center gap-1.5 shadow-lg active:scale-95 transition-transform"
              >
                <Play className="w-3.5 h-3.5 fill-black" />
                <span>
                  {upNextSession.status === 'in_progress' ? 'Resume' : 'Start Session'}
                </span>
              </button>
            </div>
          </div>
        </section>
      )}

      {/* All Done Celebration Banner if day finished */}
      {allCompletedToday && (
        <section className="px-5 pt-3">
          <div
            className={`p-4 rounded-3xl border text-center ${
              isDark ? 'bg-[#1C1C1E] border-[#2C2C2E]' : 'bg-[#F2F2F7] border-[#E5E5EA]'
            }`}
          >
            <div className="w-10 h-10 rounded-full mx-auto mb-2 flex items-center justify-center bg-[#30D158]/15 text-[#30D158]">
              <CheckCircle2 className="w-6 h-6 stroke-[2.5]" />
            </div>
            <h3 className="text-base font-bold">All done for today!</h3>
            <p className="text-xs text-[#8E8E93] mt-0.5">
              All {scheduledCount} client sessions completed. Exceptional coaching day.
            </p>
          </div>
        </section>
      )}

      {/* Inset Grouped Schedule List */}
      <section className="px-5 pt-4">
        <div className="flex items-center justify-between mb-2">
          <h2 className="text-xs font-bold uppercase tracking-wider text-[#8E8E93]">
            Today's Schedule
          </h2>
          <span className="text-[11px] font-mono text-[#8E8E93]">
            {activeDaySessions.length} {activeDaySessions.length === 1 ? 'Client' : 'Clients'}
          </span>
        </div>

        {activeDaySessions.length === 0 ? (
          <div
            className={`p-6 rounded-2xl border text-center my-2 ${
              isDark ? 'bg-[#1C1C1E] border-[#2C2C2E]' : 'bg-[#F2F2F7] border-[#E5E5EA]'
            }`}
          >
            <Clock className="w-6 h-6 text-[#8E8E93] mx-auto mb-1.5" />
            <h4 className="text-sm font-bold">No sessions scheduled</h4>
            <p className="text-xs text-[#8E8E93] mt-0.5">
              Rest day or clear agenda for this date.
            </p>
            <button
              onClick={() => openCreateSession(undefined, selectedDayIso)}
              className="mt-3 px-3.5 py-1.5 rounded-full text-xs font-bold bg-black text-white dark:bg-white dark:text-black"
            >
              + Schedule Client
            </button>
          </div>
        ) : (
          <div
            className={`rounded-3xl border divide-y overflow-hidden ${
              isDark
                ? 'bg-[#1C1C1E] border-[#2C2C2E] divide-[#2C2C2E]'
                : 'bg-white border-[#E5E5EA] divide-[#E5E5EA]'
            }`}
          >
            {activeDaySessions.map(session => {
              const isCompleted = session.status === 'completed';
              const isInProgress = session.status === 'in_progress';
              const isUpcoming = session.status === 'upcoming';
              const isRestDay = session.sessionType.toLowerCase().includes('rest');

              return (
                <div
                  key={session.id}
                  onClick={() => setActiveSessionDetailId(session.id)}
                  className="p-3.5 flex items-center justify-between gap-3 cursor-pointer hover:bg-current/5 transition-colors"
                >
                  {/* Left: Avatar Initial & Info */}
                  <div className="flex items-center gap-3 min-w-0">
                    <div
                      onClick={(e) => {
                        e.stopPropagation();
                        setSelectedClientId(session.clientId);
                      }}
                      className={`w-10 h-10 rounded-full flex items-center justify-center font-bold text-xs shrink-0 border ${
                        isDark ? 'bg-[#2C2C2E] border-[#3A3A3C] text-white' : 'bg-[#E5E5EA] border-[#D1D1D6] text-black'
                      }`}
                    >
                      {session.clientName.slice(0, 2).toUpperCase()}
                    </div>

                    <div className="min-w-0">
                      <div className="flex items-center gap-1.5">
                        <h3 className="text-sm font-bold tracking-tight truncate">
                          {session.clientName}
                        </h3>
                        {isCompleted && (
                          <CheckCircle2 className="w-3.5 h-3.5 text-[#30D158] shrink-0" />
                        )}
                      </div>

                      <div className="flex items-center gap-1.5 text-xs text-[#8E8E93] mt-0.5">
                        <span className="font-semibold text-current truncate">
                          {session.sessionType}
                        </span>
                        <span>·</span>
                        <span className="font-mono">{session.startTime}</span>
                      </div>

                      {/* Small Timer on each row */}
                      <div className="text-[10px] font-mono text-[#8E8E93] mt-0.5">
                        {isCompleted ? (
                          <span>Completed ({session.durationMin}m)</span>
                        ) : isInProgress ? (
                          <span className="text-[#30D158] font-bold animate-pulse">
                            ● In Progress
                          </span>
                        ) : (
                          <span>Starts in 45m</span>
                        )}
                      </div>
                    </div>
                  </div>

                  {/* Right: Black Pill Action Button */}
                  {!isRestDay && (
                    <div className="shrink-0">
                      {isCompleted ? (
                        <button
                          onClick={(e) => {
                            e.stopPropagation();
                            setActiveSessionDetailId(session.id);
                          }}
                          className={`px-3 py-1.5 rounded-full text-xs font-semibold border ${
                            isDark ? 'border-[#333333] text-[#8E8E93]' : 'border-[#CCCCCC] text-[#8E8E93]'
                          }`}
                        >
                          Summary
                        </button>
                      ) : (
                        <button
                          onClick={(e) => {
                            e.stopPropagation();
                            startLiveWorkout(session.id);
                          }}
                          className={`px-3.5 py-1.5 rounded-full font-bold text-xs uppercase tracking-wider flex items-center gap-1 shadow-md active:scale-95 transition-transform ${
                            isInProgress
                              ? 'bg-[#30D158] text-black font-extrabold'
                              : isDark
                                ? 'bg-white text-black'
                                : 'bg-black text-white'
                          }`}
                        >
                          <Play className="w-3 h-3 fill-current" />
                          <span>{isInProgress ? 'Resume' : 'Start'}</span>
                        </button>
                      )}
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        )}
      </section>
    </div>
  );
};

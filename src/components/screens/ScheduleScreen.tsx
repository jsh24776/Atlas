import React, { useState, useMemo } from 'react';
import { 
  ChevronLeft, 
  ChevronRight, 
  Plus, 
  Calendar as CalendarIcon, 
  Clock, 
  AlertTriangle, 
  Check, 
  MapPin, 
  ChevronRight as ArrowRight
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { getIsoDate } from '../../data/initialData';
import { Session } from '../../types/atlas';

export const ScheduleScreen: React.FC = () => {
  const { 
    sessions, 
    theme, 
    setActiveSessionDetailId, 
    openCreateSession, 
    setSelectedClientId 
  } = useAtlas();

  const isDark = theme === 'dark';
  const todayIso = getIsoDate(0);

  const [selectedDate, setSelectedDate] = useState<string>(todayIso);
  const [viewMode, setViewMode] = useState<'agenda' | 'week'>('agenda');

  // Generate 14 days for the horizontal date selector carousel (-2 to +11 days)
  const dateCarousel = useMemo(() => {
    const list = [];
    for (let i = -2; i <= 11; i++) {
      const iso = getIsoDate(i);
      const d = new Date();
      d.setDate(d.getDate() + i);
      const weekday = d.toLocaleDateString('en-US', { weekday: 'short' });
      const dayNum = d.getDate();
      const month = d.toLocaleDateString('en-US', { month: 'short' });
      
      const count = sessions.filter(s => s.date === iso && s.status !== 'cancelled').length;
      
      list.push({
        iso,
        weekday,
        dayNum,
        month,
        sessionCount: count,
        isToday: iso === todayIso
      });
    }
    return list;
  }, [sessions, todayIso]);

  // Filter sessions for selected date
  const filteredSessions = useMemo(() => {
    return sessions
      .filter(s => s.date === selectedDate)
      .sort((a, b) => a.startTime.localeCompare(b.startTime));
  }, [sessions, selectedDate]);

  // Conflict detection for selected date
  const conflicts = useMemo(() => {
    const list: string[] = [];
    for (let i = 0; i < filteredSessions.length; i++) {
      for (let j = i + 1; j < filteredSessions.length; j++) {
        const s1 = filteredSessions[i];
        const s2 = filteredSessions[j];
        if (s1.status === 'cancelled' || s2.status === 'cancelled') continue;

        // Simple hour minute parser
        const [h1, m1] = s1.startTime.split(':').map(Number);
        const [h2, m2] = s2.startTime.split(':').map(Number);
        const start1 = h1 * 60 + m1;
        const end1 = start1 + s1.durationMin;
        const start2 = h2 * 60 + m2;
        const end2 = start2 + s2.durationMin;

        if (start1 < end2 && start2 < end1) {
          list.push(`${s1.startTime} (${s1.clientName}) overlaps with ${s2.startTime} (${s2.clientName})`);
        }
      }
    }
    return list;
  }, [filteredSessions]);

  const selectedDateObj = new Date(selectedDate + 'T00:00:00');
  const formattedSelectedDate = selectedDateObj.toLocaleDateString('en-US', {
    weekday: 'long',
    month: 'short',
    day: 'numeric'
  });

  return (
    <div className="flex flex-col pb-24">
      {/* Top Header */}
      <section className="px-5 pt-4 pb-2">
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-xl font-bold tracking-tight">Schedule</h1>
            <p className="text-xs text-[#777777]">
              {formattedSelectedDate}
            </p>
          </div>

          <div className="flex items-center gap-2">
            {/* Today Shortcut Button */}
            {selectedDate !== todayIso && (
              <button
                onClick={() => setSelectedDate(todayIso)}
                className={`px-2.5 py-1 text-xs font-semibold rounded-md border transition-colors ${
                  isDark
                    ? 'bg-[#161616] border-[#2A2A2A] text-white hover:bg-[#202020]'
                    : 'bg-[#F7F7F5] border-[#E3E3E0] text-[#0A0A0A] hover:bg-[#EFEFED]'
                }`}
              >
                Today
              </button>
            )}

            {/* View Mode Toggle */}
            <div
              className={`flex items-center p-0.5 rounded-lg border text-xs font-medium ${
                isDark ? 'bg-[#141414] border-[#222222]' : 'bg-[#EFEFED] border-[#E0E0DE]'
              }`}
            >
              <button
                onClick={() => setViewMode('agenda')}
                className={`px-2.5 py-1 rounded-[6px] transition-all ${
                  viewMode === 'agenda'
                    ? isDark
                      ? 'bg-white text-black font-semibold'
                      : 'bg-black text-white font-semibold'
                    : 'text-[#777777]'
                }`}
              >
                Day
              </button>
              <button
                onClick={() => setViewMode('week')}
                className={`px-2.5 py-1 rounded-[6px] transition-all ${
                  viewMode === 'week'
                    ? isDark
                      ? 'bg-white text-black font-semibold'
                      : 'bg-black text-white font-semibold'
                    : 'text-[#777777]'
                }`}
              >
                Week
              </button>
            </div>
          </div>
        </div>
      </section>

      {/* Horizontal Date Selector Carousel */}
      <section className="py-2 border-y border-current/5">
        <div className="flex items-center gap-1.5 px-4 overflow-x-auto no-scrollbar touch-scroll">
          {dateCarousel.map((item) => {
            const isSelected = item.iso === selectedDate;
            return (
              <button
                key={item.iso}
                onClick={() => setSelectedDate(item.iso)}
                className={`flex flex-col items-center justify-between min-w-[50px] h-[66px] py-2 px-1 rounded-xl transition-all select-none active:scale-95 ${
                  isSelected
                    ? isDark
                      ? 'bg-white text-black font-bold shadow-md'
                      : 'bg-black text-white font-bold shadow-md'
                    : isDark
                      ? 'bg-[#111111] hover:bg-[#181818] text-[#999999] border border-[#1C1C1C]'
                      : 'bg-[#F7F7F5] hover:bg-[#EFEFED] text-[#666666] border border-[#E8E8E5]'
                }`}
              >
                <span className="text-[10px] font-semibold tracking-wider uppercase">
                  {item.weekday}
                </span>
                <span className="text-sm font-mono font-bold leading-tight">
                  {item.dayNum}
                </span>

                {/* Dot indicator for sessions */}
                <div className="h-1 flex items-center justify-center">
                  {item.sessionCount > 0 ? (
                    <div
                      className={`w-1 h-1 rounded-full ${
                        isSelected
                          ? isDark
                            ? 'bg-black'
                            : 'bg-white'
                          : isDark
                            ? 'bg-white/80'
                            : 'bg-black/80'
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

      {/* Conflict Warning if overlapping sessions detected */}
      {conflicts.length > 0 && (
        <section className="px-5 pt-3">
          <div className="p-3 rounded-xl border border-red-500/40 bg-red-500/10 text-red-400 text-xs flex items-start gap-2.5">
            <AlertTriangle className="w-4 h-4 shrink-0 mt-0.5" />
            <div>
              <p className="font-bold">Schedule Conflict Detected</p>
              {conflicts.map((c, i) => (
                <p key={i} className="text-[11px] opacity-90 mt-0.5">
                  {c}
                </p>
              ))}
            </div>
          </div>
        </section>
      )}

      {/* Main Agenda View or Week View */}
      {viewMode === 'agenda' ? (
        <section className="px-5 pt-4">
          <div className="flex items-center justify-between mb-3">
            <h2 className="text-xs font-bold uppercase tracking-wider text-[#777777]">
              Agenda · {filteredSessions.length} {filteredSessions.length === 1 ? 'Session' : 'Sessions'}
            </h2>
            <span className="text-[11px] font-mono text-[#777777]">
              {selectedDate === todayIso ? 'Today' : formattedSelectedDate}
            </span>
          </div>

          {filteredSessions.length === 0 ? (
            <div
              className={`p-8 rounded-2xl border text-center my-4 ${
                isDark
                  ? 'bg-[#111111] border-[#1F1F1F]'
                  : 'bg-[#F7F7F5] border-[#E3E3E0]'
              }`}
            >
              <CalendarIcon className="w-8 h-8 text-[#777777] mx-auto mb-2 opacity-60" />
              <h3 className="text-sm font-bold">No sessions on this date</h3>
              <p className="text-xs text-[#777777] mt-1 max-w-[220px] mx-auto">
                No appointments booked for {formattedSelectedDate}.
              </p>
              <button
                onClick={() => openCreateSession(undefined, selectedDate)}
                className="mt-4 px-3.5 py-1.5 rounded-lg bg-black text-white dark:bg-white dark:text-black font-semibold text-xs"
              >
                + Book Session
              </button>
            </div>
          ) : (
            <div className="relative pl-6 space-y-3 before:absolute before:left-2 before:top-2 before:bottom-2 before:w-[1px] before:bg-current/10">
              {filteredSessions.map((session) => {
                const isCompleted = session.status === 'completed';
                const isLive = session.status === 'in_progress';
                const isCancelled = session.status === 'cancelled';

                return (
                  <div key={session.id} className="relative group">
                    {/* Timeline dot marker */}
                    <div
                      className={`absolute -left-[27px] top-4 w-3 h-3 rounded-full border-2 transition-colors ${
                        isLive
                          ? 'bg-white border-black dark:border-white ring-2 ring-white/30'
                          : isCompleted
                            ? isDark
                              ? 'bg-[#333333] border-[#111111]'
                              : 'bg-[#BBBBBB] border-white'
                            : isDark
                              ? 'bg-white border-[#111111]'
                              : 'bg-black border-white'
                      }`}
                    />

                    <div
                      onClick={() => setActiveSessionDetailId(session.id)}
                      className={`p-3.5 rounded-xl border transition-all cursor-pointer active:scale-[0.99] ${
                        isLive
                          ? isDark
                            ? 'bg-[#191919] border-white/50'
                            : 'bg-[#FFFFFF] border-black shadow-sm'
                          : isDark
                            ? 'bg-[#111111] hover:bg-[#161616] border-[#1F1F1F]'
                            : 'bg-white hover:bg-[#F9F9F8] border-[#E8E8E5]'
                      }`}
                    >
                      {/* Session Top: Time + Status */}
                      <div className="flex items-center justify-between mb-1.5">
                        <div className="flex items-center gap-2">
                          <span className="font-mono text-xs font-bold tracking-tight">
                            {session.startTime}
                          </span>
                          <span className="text-[11px] text-[#777777]">
                            ({session.durationMin} min)
                          </span>
                        </div>

                        <span
                          className={`text-[10px] font-mono uppercase tracking-wider px-2 py-0.5 rounded font-semibold ${
                            isCompleted
                              ? 'bg-black/10 dark:bg-white/10 text-[#777777]'
                              : isLive
                                ? 'bg-white text-black dark:bg-white dark:text-black'
                                : isCancelled
                                  ? 'bg-red-500/10 text-red-400'
                                  : isDark
                                    ? 'bg-[#1C1C1C] text-[#AAAAAA]'
                                    : 'bg-[#EFEFED] text-[#444444]'
                          }`}
                        >
                          {session.status.replace('_', ' ')}
                        </span>
                      </div>

                      {/* Client + Title */}
                      <div className="flex items-center justify-between">
                        <div>
                          <div className="flex items-center gap-2">
                            <span className="text-sm font-bold tracking-tight">
                              {session.clientName}
                            </span>
                            <span className="text-xs text-[#777777]">
                              · {session.sessionType}
                            </span>
                          </div>
                          <p className="text-xs text-[#999999] truncate mt-0.5">
                            {session.title}
                          </p>
                        </div>
                        <ArrowRight className="w-4 h-4 text-[#777777] shrink-0" />
                      </div>

                      {/* Location & Notes footer */}
                      {(session.location || session.notes) && (
                        <div className="mt-2 pt-2 border-t border-current/5 flex items-center justify-between text-[11px] text-[#777777]">
                          <span className="truncate">
                            {session.location || 'Coaching Bay'}
                          </span>
                          {session.notes && (
                            <span className="truncate max-w-[140px] italic">
                              "{session.notes}"
                            </span>
                          )}
                        </div>
                      )}
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </section>
      ) : (
        /* Week Overview Mode */
        <section className="px-5 pt-4 space-y-3">
          <h2 className="text-xs font-bold uppercase tracking-wider text-[#777777]">
            7-Day Schedule Summary
          </h2>
          {dateCarousel.slice(2, 9).map((day) => {
            const daySessions = sessions
              .filter(s => s.date === day.iso && s.status !== 'cancelled')
              .sort((a, b) => a.startTime.localeCompare(b.startTime));

            return (
              <div
                key={day.iso}
                onClick={() => {
                  setSelectedDate(day.iso);
                  setViewMode('agenda');
                }}
                className={`p-3 rounded-xl border transition-all cursor-pointer ${
                  day.iso === selectedDate
                    ? isDark
                      ? 'bg-[#191919] border-white/40'
                      : 'bg-[#FFFFFF] border-black'
                    : isDark
                      ? 'bg-[#111111] border-[#1F1F1F]'
                      : 'bg-[#F7F7F5] border-[#E3E3E0]'
                }`}
              >
                <div className="flex items-center justify-between mb-2">
                  <div className="flex items-center gap-2">
                    <span className="text-xs font-bold font-mono">
                      {day.weekday} {day.dayNum} {day.month}
                    </span>
                    {day.isToday && (
                      <span className="text-[10px] font-bold uppercase tracking-wider px-1.5 py-0.2 rounded bg-black text-white dark:bg-white dark:text-black">
                        Today
                      </span>
                    )}
                  </div>
                  <span className="text-xs text-[#777777] font-mono">
                    {daySessions.length} {daySessions.length === 1 ? 'session' : 'sessions'}
                  </span>
                </div>

                {daySessions.length > 0 ? (
                  <div className="space-y-1">
                    {daySessions.map(s => (
                      <div
                        key={s.id}
                        className="text-xs flex items-center justify-between text-[#888888] truncate"
                      >
                        <span className="font-mono">{s.startTime}</span>
                        <span className="font-medium text-current truncate mx-2">
                          {s.clientName}
                        </span>
                        <span className="text-[11px] text-[#777777] truncate">
                          {s.title}
                        </span>
                      </div>
                    ))}
                  </div>
                ) : (
                  <p className="text-xs text-[#777777] italic">No sessions booked</p>
                )}
              </div>
            );
          })}
        </section>
      )}

      {/* Floating Sticky New Session CTA in Natural Thumb Zone */}
      <div className="fixed bottom-20 left-1/2 -translate-x-1/2 w-full max-w-[370px] px-4 pointer-events-auto z-20">
        <button
          onClick={() => openCreateSession(undefined, selectedDate)}
          className="w-full h-12 rounded-xl bg-black text-white dark:bg-white dark:text-black font-bold text-xs uppercase tracking-wider flex items-center justify-center gap-2 shadow-xl active:scale-[0.98] transition-transform"
        >
          <Plus className="w-4 h-4 stroke-[2.5]" />
          <span>New Session</span>
        </button>
      </div>
    </div>
  );
};

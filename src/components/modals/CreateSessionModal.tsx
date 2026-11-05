import React, { useState, useMemo } from 'react';
import { 
  X, 
  Calendar, 
  Clock, 
  User, 
  Dumbbell, 
  AlertTriangle, 
  MapPin,
  Check
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { TopAppBar } from '../mobile/TopAppBar';

export const CreateSessionModal: React.FC = () => {
  const { 
    isCreateSessionOpen, 
    closeCreateSession, 
    createSessionInitialData, 
    clients, 
    workouts, 
    sessions, 
    addSession, 
    theme 
  } = useAtlas();

  const isDark = theme === 'dark';

  const [clientId, setClientId] = useState<string>(
    createSessionInitialData.clientId || (clients[0]?.id ?? '')
  );
  const [sessionType, setSessionType] = useState('Strength & Conditioning');
  const [customTitle, setCustomTitle] = useState('');
  const [date, setDate] = useState(
    createSessionInitialData.date || new Date().toISOString().split('T')[0]
  );
  const [startTime, setStartTime] = useState('09:00');
  const [durationMin, setDurationMin] = useState(60);
  const [workoutId, setWorkoutId] = useState<string>('');
  const [location, setLocation] = useState('Platform 1');
  const [notes, setNotes] = useState('');

  // Conflict check in real-time
  const conflictWarning = useMemo(() => {
    if (!date || !startTime) return null;
    const [h, m] = startTime.split(':').map(Number);
    const newStart = h * 60 + m;
    const newEnd = newStart + durationMin;

    const daySessions = sessions.filter(s => s.date === date && s.status !== 'cancelled');
    for (const s of daySessions) {
      const [sh, sm] = s.startTime.split(':').map(Number);
      const exStart = sh * 60 + sm;
      const exEnd = exStart + s.durationMin;

      if (newStart < exEnd && exStart < newEnd) {
        return `Overlaps with ${s.clientName} (${s.startTime} - ${s.durationMin}m)`;
      }
    }
    return null;
  }, [sessions, date, startTime, durationMin]);

  if (!isCreateSessionOpen) return null;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const selectedClient = clients.find(c => c.id === clientId);
    if (!selectedClient) return;

    addSession({
      clientId,
      clientName: selectedClient.name,
      title: customTitle.trim() || `${sessionType} with ${selectedClient.name.split(' ')[0]}`,
      sessionType,
      date,
      startTime,
      durationMin: Number(durationMin),
      status: 'upcoming',
      workoutId: workoutId || undefined,
      location,
      notes: notes.trim() || undefined
    });

    closeCreateSession();
  };

  return (
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-black/70 backdrop-blur-xs select-none">
      <div 
        className="absolute inset-0" 
        onClick={closeCreateSession} 
      />

      <div
        className={`relative z-10 w-full max-w-[420px] rounded-t-3xl sm:rounded-3xl border p-5 max-h-[90vh] overflow-y-auto no-scrollbar shadow-2xl animate-in slide-in-from-bottom duration-200 ${
          isDark
            ? 'bg-[#0E0E0E] border-[#222222] text-white'
            : 'bg-white border-[#E3E3E0] text-[#0A0A0A]'
        }`}
      >
        <div className="flex items-center justify-between pb-3 border-b border-current/10 mb-4">
          <div>
            <h2 className="text-base font-bold tracking-tight">
              Schedule Training Session
            </h2>
            <p className="text-[11px] text-[#777777]">
              Book appointment on coach agenda
            </p>
          </div>

          <button
            onClick={closeCreateSession}
            className="p-1.5 rounded-full hover:bg-current/10 text-[#777777]"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Real-time Conflict Alert */}
        {conflictWarning && (
          <div className="mb-4 p-3 rounded-xl border border-amber-500/30 bg-amber-500/10 text-amber-400 text-xs flex items-center gap-2">
            <AlertTriangle className="w-4 h-4 shrink-0" />
            <span className="font-medium">{conflictWarning}</span>
          </div>
        )}

        <form onSubmit={handleSubmit} className="space-y-3.5">
          {/* Client Selection */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Select Client *
            </label>
            <select
              value={clientId}
              onChange={(e) => setClientId(e.target.value)}
              className={`w-full p-2.5 text-xs font-semibold rounded-xl border bg-transparent focus:outline-none ${
                isDark ? 'border-[#262626] bg-[#141414]' : 'border-[#CCCCCC] bg-[#F7F7F5]'
              }`}
            >
              {clients.map(c => (
                <option key={c.id} value={c.id} className="text-black">
                  {c.name} ({c.status})
                </option>
              ))}
            </select>
          </div>

          {/* Session Focus / Type */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Training Focus
            </label>
            <div className="grid grid-cols-3 gap-1.5">
              {[
                'Strength & Conditioning',
                'Hypertrophy',
                'Olympic Lifting',
                'Conditioning Engine',
                'Mobility & Rehab',
                'Assessment'
              ].map(type => (
                <button
                  type="button"
                  key={type}
                  onClick={() => setSessionType(type)}
                  className={`p-2 text-[10px] font-semibold rounded-lg border text-center truncate transition-all ${
                    sessionType === type
                      ? isDark
                        ? 'bg-white text-black border-white font-bold'
                        : 'bg-black text-white border-black font-bold'
                      : isDark
                        ? 'bg-[#141414] border-[#222222] text-[#777777]'
                        : 'bg-[#F7F7F5] border-[#E3E3E0] text-[#666666]'
                  }`}
                >
                  {type}
                </button>
              ))}
            </div>
          </div>

          {/* Date & Start Time */}
          <div className="grid grid-cols-2 gap-3">
            <div className="space-y-1">
              <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
                Date *
              </label>
              <input
                type="date"
                required
                value={date}
                onChange={(e) => setDate(e.target.value)}
                className={`w-full p-2 text-xs font-mono font-bold rounded-xl border bg-transparent focus:outline-none ${
                  isDark ? 'border-[#262626]' : 'border-[#CCCCCC]'
                }`}
              />
            </div>

            <div className="space-y-1">
              <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
                Start Time *
              </label>
              <input
                type="time"
                required
                value={startTime}
                onChange={(e) => setStartTime(e.target.value)}
                className={`w-full p-2 text-xs font-mono font-bold rounded-xl border bg-transparent focus:outline-none ${
                  isDark ? 'border-[#262626]' : 'border-[#CCCCCC]'
                }`}
              />
            </div>
          </div>

          {/* Duration & Location */}
          <div className="grid grid-cols-2 gap-3">
            <div className="space-y-1">
              <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
                Duration
              </label>
              <div className="flex items-center gap-1">
                {[45, 60, 75, 90].map(mins => (
                  <button
                    type="button"
                    key={mins}
                    onClick={() => setDurationMin(mins)}
                    className={`flex-1 py-1.5 text-[11px] font-mono rounded-lg border text-center transition-all ${
                      durationMin === mins
                        ? isDark ? 'bg-white text-black font-bold' : 'bg-black text-white font-bold'
                        : 'text-[#777777] border-current/15'
                    }`}
                  >
                    {mins}m
                  </button>
                ))}
              </div>
            </div>

            <div className="space-y-1">
              <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
                Location / Bay
              </label>
              <select
                value={location}
                onChange={(e) => setLocation(e.target.value)}
                className={`w-full p-2 text-xs rounded-xl border bg-transparent focus:outline-none ${
                  isDark ? 'border-[#262626] bg-[#141414]' : 'border-[#CCCCCC] bg-[#F7F7F5]'
                }`}
              >
                <option value="Platform 1" className="text-black">Platform 1</option>
                <option value="Platform 2" className="text-black">Platform 2</option>
                <option value="Lifting Bay 2" className="text-black">Lifting Bay 2</option>
                <option value="Rack 3" className="text-black">Rack 3</option>
                <option value="Turf Track" className="text-black">Turf Track</option>
                <option value="Studio B" className="text-black">Studio B</option>
              </select>
            </div>
          </div>

          {/* Optional Workout Template */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Attach Workout Template (Optional)
            </label>
            <select
              value={workoutId}
              onChange={(e) => setWorkoutId(e.target.value)}
              className={`w-full p-2.5 text-xs rounded-xl border bg-transparent focus:outline-none ${
                isDark ? 'border-[#262626] bg-[#141414]' : 'border-[#CCCCCC] bg-[#F7F7F5]'
              }`}
            >
              <option value="" className="text-black">None / Freestyle Coaching</option>
              {workouts.map(w => (
                <option key={w.id} value={w.id} className="text-black">
                  {w.title} ({w.focus} · {w.exercises.length} ex)
                </option>
              ))}
            </select>
          </div>

          {/* Notes */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Session Instructions / Notes
            </label>
            <input
              type="text"
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
              placeholder="e.g. Test 3RM barbell squat, ensure 90/90 warmup."
              className={`w-full p-2.5 text-xs rounded-xl border bg-transparent focus:outline-none ${
                isDark ? 'border-[#262626]' : 'border-[#CCCCCC]'
              }`}
            />
          </div>

          {/* Submit */}
          <div className="pt-2">
            <button
              type="submit"
              className="w-full h-12 rounded-xl bg-black text-white dark:bg-white dark:text-black font-bold text-xs uppercase tracking-wider flex items-center justify-center gap-2 shadow-xl active:scale-[0.98] transition-transform"
            >
              <Check className="w-4 h-4 stroke-[2.5]" />
              <span>Confirm & Schedule</span>
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

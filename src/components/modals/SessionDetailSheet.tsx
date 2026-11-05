import React, { useState } from 'react';
import { 
  X, 
  Clock, 
  MapPin, 
  User, 
  Dumbbell, 
  CheckCircle, 
  AlertCircle, 
  Calendar, 
  Trash2,
  ChevronRight,
  Save
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { SessionStatus } from '../../types/atlas';

export const SessionDetailSheet: React.FC = () => {
  const { 
    activeSessionDetailId, 
    setActiveSessionDetailId, 
    sessions, 
    workouts, 
    theme, 
    updateSessionStatus, 
    deleteSession, 
    setSelectedClientId,
    setSelectedWorkoutId,
    rescheduleSession 
  } = useAtlas();

  const isDark = theme === 'dark';
  const session = sessions.find(s => s.id === activeSessionDetailId);

  const [notes, setNotes] = useState(session?.notes || '');
  const [isRescheduling, setIsRescheduling] = useState(false);
  const [newDate, setNewDate] = useState(session?.date || '');
  const [newTime, setNewTime] = useState(session?.startTime || '');

  if (!session) return null;

  const linkedWorkout = workouts.find(w => w.id === session.workoutId);

  const handleStatusChange = (status: SessionStatus) => {
    updateSessionStatus(session.id, status, notes);
  };

  const handleSaveNotes = () => {
    updateSessionStatus(session.id, session.status, notes);
  };

  const handleReschedule = (e: React.FormEvent) => {
    e.preventDefault();
    if (!newDate || !newTime) return;
    rescheduleSession(session.id, newDate, newTime);
    setIsRescheduling(false);
  };

  return (
    <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/60 backdrop-blur-xs select-none">
      {/* Backdrop click to dismiss */}
      <div 
        className="absolute inset-0" 
        onClick={() => setActiveSessionDetailId(null)} 
      />

      {/* Sheet Container */}
      <div
        className={`relative z-10 w-full max-w-[420px] rounded-t-3xl border-t border-x p-5 pt-3 max-h-[85vh] overflow-y-auto no-scrollbar shadow-2xl animate-in slide-in-from-bottom duration-200 ${
          isDark
            ? 'bg-[#0E0E0E] border-[#222222] text-white'
            : 'bg-white border-[#E3E3E0] text-[#0A0A0A]'
        }`}
      >
        {/* Grab Handle */}
        <div className="w-10 h-1 rounded-full bg-current/20 mx-auto mb-3" />

        {/* Header */}
        <div className="flex items-start justify-between pb-3 border-b border-current/10">
          <div>
            <span className="text-[10px] font-mono uppercase tracking-wider text-[#777777]">
              Session Dossier
            </span>
            <h2 className="text-lg font-bold tracking-tight">
              {session.title}
            </h2>
            <div className="flex items-center gap-2 text-xs text-[#777777] mt-0.5 font-mono">
              <span className="flex items-center gap-1">
                <Clock className="w-3 h-3" />
                {session.startTime} ({session.durationMin} min)
              </span>
              <span>·</span>
              <span>{session.date}</span>
            </div>
          </div>

          <button
            onClick={() => setActiveSessionDetailId(null)}
            className="p-1.5 rounded-full hover:bg-current/10 text-[#777777]"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Client Row */}
        <div
          onClick={() => {
            setActiveSessionDetailId(null);
            setSelectedClientId(session.clientId);
          }}
          className={`flex items-center justify-between p-3 rounded-xl border my-3 cursor-pointer transition-colors ${
            isDark ? 'bg-[#141414] border-[#222222]' : 'bg-[#F7F7F5] border-[#E8E8E5]'
          }`}
        >
          <div className="flex items-center gap-2.5">
            <div className="w-9 h-9 rounded-full bg-current/10 flex items-center justify-center font-bold text-xs">
              {session.clientName.slice(0, 2).toUpperCase()}
            </div>
            <div>
              <h4 className="text-xs font-bold">{session.clientName}</h4>
              <p className="text-[11px] text-[#777777]">Tap to open full profile & progress</p>
            </div>
          </div>
          <ChevronRight className="w-4 h-4 text-[#777777]" />
        </div>

        {/* Attendance Status Picker */}
        <div className="my-3">
          <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777] block mb-2">
            Attendance & Execution Status
          </label>
          <div className="grid grid-cols-4 gap-1.5">
            {[
              { id: 'completed', label: 'Completed' },
              { id: 'in_progress', label: 'In Progress' },
              { id: 'upcoming', label: 'Upcoming' },
              { id: 'cancelled', label: 'Cancelled' }
            ].map(st => (
              <button
                key={st.id}
                onClick={() => handleStatusChange(st.id as SessionStatus)}
                className={`py-2 px-1 text-[10px] font-bold uppercase tracking-wider rounded-lg border transition-all text-center truncate ${
                  session.status === st.id
                    ? isDark
                      ? 'bg-white text-black border-white'
                      : 'bg-black text-white border-black'
                    : isDark
                      ? 'bg-[#141414] border-[#242424] text-[#777777]'
                      : 'bg-[#F7F7F5] border-[#E3E3E0] text-[#666666]'
                }`}
              >
                {st.label}
              </button>
            ))}
          </div>
        </div>

        {/* Linked Workout Template if exists */}
        {linkedWorkout && (
          <div
            onClick={() => {
              setActiveSessionDetailId(null);
              setSelectedWorkoutId(linkedWorkout.id);
            }}
            className={`p-3 rounded-xl border my-3 cursor-pointer transition-colors ${
              isDark ? 'bg-[#141414] border-[#222222]' : 'bg-[#F7F7F5] border-[#E8E8E5]'
            }`}
          >
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-2">
                <Dumbbell className="w-4 h-4 text-[#777777]" />
                <div>
                  <h4 className="text-xs font-bold">{linkedWorkout.title}</h4>
                  <p className="text-[10px] text-[#777777]">
                    {linkedWorkout.exercises.length} Exercises · Target RPE {linkedWorkout.targetRPE}
                  </p>
                </div>
              </div>
              <ChevronRight className="w-4 h-4 text-[#777777]" />
            </div>
          </div>
        )}

        {/* Session Coaching Notes */}
        <div className="my-3 space-y-1.5">
          <div className="flex items-center justify-between">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Session Log & Coaching Notes
            </label>
            <button
              onClick={handleSaveNotes}
              className="text-[11px] font-bold underline flex items-center gap-1"
            >
              <Save className="w-3 h-3" />
              <span>Save</span>
            </button>
          </div>
          <textarea
            rows={3}
            value={notes}
            onChange={(e) => setNotes(e.target.value)}
            placeholder="Barbell velocity, mobility check, athlete fatigue level..."
            className={`w-full p-2.5 text-xs rounded-xl border bg-transparent focus:outline-none ${
              isDark ? 'border-[#262626] focus:border-white' : 'border-[#DCDCD9] focus:border-black'
            }`}
          />
        </div>

        {/* Reschedule Form Toggle */}
        {isRescheduling ? (
          <form onSubmit={handleReschedule} className="my-3 p-3 rounded-xl border space-y-2 border-current/20">
            <h4 className="text-xs font-bold">Reschedule Appointment</h4>
            <div className="grid grid-cols-2 gap-2">
              <input
                type="date"
                value={newDate}
                onChange={(e) => setNewDate(e.target.value)}
                className="p-2 text-xs font-mono rounded border bg-transparent border-current/20"
              />
              <input
                type="time"
                value={newTime}
                onChange={(e) => setNewTime(e.target.value)}
                className="p-2 text-xs font-mono rounded border bg-transparent border-current/20"
              />
            </div>
            <div className="flex items-center justify-end gap-2 pt-1">
              <button
                type="button"
                onClick={() => setIsRescheduling(false)}
                className="px-2.5 py-1 text-xs text-[#777777]"
              >
                Cancel
              </button>
              <button
                type="submit"
                className="px-3 py-1 text-xs font-bold rounded bg-black text-white dark:bg-white dark:text-black"
              >
                Confirm
              </button>
            </div>
          </form>
        ) : (
          <div className="flex items-center justify-between pt-3 border-t border-current/10 text-xs">
            <button
              onClick={() => setIsRescheduling(true)}
              className="text-xs font-semibold underline text-[#888888] hover:text-current"
            >
              Reschedule Session
            </button>

            <button
              onClick={() => deleteSession(session.id)}
              className="text-xs font-semibold text-red-400 hover:text-red-500 flex items-center gap-1"
            >
              <Trash2 className="w-3.5 h-3.5" />
              <span>Cancel Session</span>
            </button>
          </div>
        )}
      </div>
    </div>
  );
};

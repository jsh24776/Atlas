import React, { useState } from 'react';
import { X, Send, Calendar, Clock, Check } from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { getIsoDate } from '../../data/initialData';

export const AssignWorkoutModal: React.FC = () => {
  const { 
    isAssignWorkoutModalOpen, 
    closeAssignWorkout, 
    workoutToAssignId, 
    workouts, 
    clients, 
    assignWorkoutToClient, 
    theme,
    setActiveTab,
    setSelectedWorkoutId 
  } = useAtlas();

  const isDark = theme === 'dark';
  const workout = workouts.find(w => w.id === workoutToAssignId);

  const [selectedClientId, setLocalClientId] = useState<string>(clients[0]?.id || '');
  const [date, setDate] = useState<string>(getIsoDate(0));
  const [time, setTime] = useState<string>('09:00');

  if (!isAssignWorkoutModalOpen || !workout) return null;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedClientId) return;

    assignWorkoutToClient(workout.id, selectedClientId, date, time);
    closeAssignWorkout();
    setSelectedWorkoutId(null);
    setActiveTab('schedule');
  };

  return (
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-black/70 backdrop-blur-xs select-none">
      <div 
        className="absolute inset-0" 
        onClick={closeAssignWorkout} 
      />

      <div
        className={`relative z-10 w-full max-w-[400px] rounded-t-3xl sm:rounded-3xl border p-5 shadow-2xl animate-in slide-in-from-bottom duration-200 ${
          isDark
            ? 'bg-[#0E0E0E] border-[#222222] text-white'
            : 'bg-white border-[#E3E3E0] text-[#0A0A0A]'
        }`}
      >
        <div className="flex items-center justify-between pb-3 border-b border-current/10 mb-4">
          <div>
            <h2 className="text-base font-bold tracking-tight">
              Assign Workout
            </h2>
            <p className="text-[11px] text-[#777777] truncate max-w-[260px]">
              {workout.title} ({workout.focus})
            </p>
          </div>

          <button
            onClick={closeAssignWorkout}
            className="p-1.5 rounded-full hover:bg-current/10 text-[#777777]"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="space-y-3.5">
          {/* Select Client */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Assign to Client *
            </label>
            <select
              value={selectedClientId}
              onChange={(e) => setLocalClientId(e.target.value)}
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

          {/* Date & Time */}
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
                value={time}
                onChange={(e) => setTime(e.target.value)}
                className={`w-full p-2 text-xs font-mono font-bold rounded-xl border bg-transparent focus:outline-none ${
                  isDark ? 'border-[#262626]' : 'border-[#CCCCCC]'
                }`}
              />
            </div>
          </div>

          {/* Summary Box */}
          <div
            className={`p-3 rounded-xl border text-xs space-y-1 ${
              isDark ? 'bg-[#141414] border-[#222222]' : 'bg-[#F7F7F5] border-[#E8E8E5]'
            }`}
          >
            <span className="text-[10px] uppercase font-bold text-[#777777] block">
              Program Parameters
            </span>
            <div className="flex justify-between font-mono text-[11px]">
              <span className="text-[#777777]">Exercises</span>
              <span>{workout.exercises.length}</span>
            </div>
            <div className="flex justify-between font-mono text-[11px]">
              <span className="text-[#777777]">Est. Duration</span>
              <span>{workout.estimatedDurationMin} mins</span>
            </div>
            <div className="flex justify-between font-mono text-[11px]">
              <span className="text-[#777777]">Target Intensity</span>
              <span>RPE {workout.targetRPE}</span>
            </div>
          </div>

          {/* Submit Button */}
          <div className="pt-2">
            <button
              type="submit"
              className="w-full h-12 rounded-xl bg-black text-white dark:bg-white dark:text-black font-bold text-xs uppercase tracking-wider flex items-center justify-center gap-2 shadow-xl active:scale-[0.98] transition-transform"
            >
              <Send className="w-4 h-4 stroke-[2.2]" />
              <span>Assign & Place on Schedule</span>
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

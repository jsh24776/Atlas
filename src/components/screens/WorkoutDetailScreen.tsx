import React from 'react';
import { 
  ChevronLeft, 
  Clock, 
  Flame, 
  Send, 
  Edit3, 
  Copy, 
  Dumbbell, 
  CheckCircle2,
  Timer
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { TopAppBar } from '../mobile/TopAppBar';

interface WorkoutDetailScreenProps {
  workoutId: string;
}

export const WorkoutDetailScreen: React.FC<WorkoutDetailScreenProps> = ({ workoutId }) => {
  const { 
    workouts, 
    theme, 
    setSelectedWorkoutId, 
    openAssignWorkout, 
    addWorkout,
    showToast 
  } = useAtlas();

  const isDark = theme === 'dark';
  const workout = workouts.find(w => w.id === workoutId);

  if (!workout) {
    return (
      <div className="p-8 text-center">
        <p className="text-sm">Workout template not found.</p>
        <button
          onClick={() => setSelectedWorkoutId(null)}
          className="mt-4 text-xs underline font-semibold"
        >
          Back to Workouts
        </button>
      </div>
    );
  }

  const handleDuplicate = () => {
    const duplicated = addWorkout({
      title: `${workout.title} (Copy)`,
      focus: workout.focus,
      estimatedDurationMin: workout.estimatedDurationMin,
      targetRPE: workout.targetRPE,
      description: workout.description,
      exercises: workout.exercises.map(e => ({ ...e, id: `ex-${Date.now()}-${Math.random()}` }))
    });
    setSelectedWorkoutId(duplicated.id);
    showToast("Workout duplicated");
  };

  return (
    <div className="flex flex-col pb-28">
      <TopAppBar
        title={workout.title}
        subtitle="Workout Program"
        showBack
        onBack={() => setSelectedWorkoutId(null)}
        rightAction={
          <button
            onClick={handleDuplicate}
            className="min-h-[44px] min-w-[44px] flex items-center justify-center -mr-2 text-xs hover:opacity-80 active:scale-95"
            title="Duplicate Template"
          >
            <Copy className="w-4 h-4" />
          </button>
        }
      />

      {/* Program Header */}
      <section className="px-5 pt-4 pb-3">
        <div className="flex items-center gap-2 mb-1.5">
          <span
            className={`text-[10px] font-mono uppercase tracking-wider px-2 py-0.5 rounded font-bold ${
              isDark ? 'bg-white text-black' : 'bg-black text-white'
            }`}
          >
            {workout.focus}
          </span>
          <span className="text-xs text-[#777777] font-mono">
            {workout.exercises.length} Exercises
          </span>
        </div>

        <h1 className="text-xl font-bold tracking-tight">
          {workout.title}
        </h1>
        <p className="text-xs text-[#777777] mt-1 leading-relaxed">
          {workout.description}
        </p>

        {/* Stats Strip */}
        <div
          className={`grid grid-cols-2 rounded-xl border p-3 text-center mt-3 ${
            isDark ? 'bg-[#111111] border-[#1F1F1F]' : 'bg-[#F7F7F5] border-[#E3E3E0]'
          }`}
        >
          <div className="flex flex-col items-center">
            <span className="text-[10px] uppercase tracking-wider text-[#777777]">
              Est. Duration
            </span>
            <span className="text-base font-bold font-mono mt-0.5 flex items-center gap-1">
              <Clock className="w-3.5 h-3.5 text-[#777777]" />
              {workout.estimatedDurationMin} min
            </span>
          </div>

          <div className="flex flex-col items-center border-l border-current/10">
            <span className="text-[10px] uppercase tracking-wider text-[#777777]">
              Target Effort
            </span>
            <span className="text-base font-bold font-mono mt-0.5 flex items-center gap-1">
              <Flame className="w-3.5 h-3.5 text-[#777777]" />
              RPE {workout.targetRPE} / 10
            </span>
          </div>
        </div>
      </section>

      {/* Exercises Breakdown */}
      <section className="px-5 pt-2 space-y-3">
        <div className="flex items-center justify-between">
          <h2 className="text-xs font-bold uppercase tracking-wider text-[#777777]">
            Exercise Sequence
          </h2>
          <span className="text-[11px] font-mono text-[#777777]">
            Strict Execution
          </span>
        </div>

        <div className="space-y-3">
          {workout.exercises.map((exercise, index) => (
            <div
              key={exercise.id}
              className={`p-3.5 rounded-xl border ${
                isDark ? 'bg-[#111111] border-[#1E1E1E]' : 'bg-white border-[#E8E8E5]'
              }`}
            >
              {/* Exercise Title & Index */}
              <div className="flex items-center justify-between mb-2">
                <div className="flex items-center gap-2">
                  <span className="w-5 h-5 rounded font-mono font-bold text-xs flex items-center justify-center bg-current/10">
                    {index + 1}
                  </span>
                  <h3 className="text-sm font-bold tracking-tight">
                    {exercise.name}
                  </h3>
                </div>
              </div>

              {/* Parameters Grid */}
              <div
                className={`grid grid-cols-4 rounded-lg p-2 text-center text-xs font-mono my-2 ${
                  isDark ? 'bg-[#181818]' : 'bg-[#F7F7F5]'
                }`}
              >
                <div>
                  <span className="text-[9px] uppercase text-[#777777] block">Sets</span>
                  <span className="font-bold">{exercise.sets}</span>
                </div>
                <div>
                  <span className="text-[9px] uppercase text-[#777777] block">Reps</span>
                  <span className="font-bold">{exercise.reps}</span>
                </div>
                <div>
                  <span className="text-[9px] uppercase text-[#777777] block">Load</span>
                  <span className="font-bold truncate px-1">{exercise.load}</span>
                </div>
                <div>
                  <span className="text-[9px] uppercase text-[#777777] block">Rest</span>
                  <span className="font-bold">{exercise.restSec}s</span>
                </div>
              </div>

              {/* Coaching Notes */}
              {exercise.notes && (
                <p className="text-[11px] text-[#777777] mt-2 italic leading-normal border-t border-current/5 pt-1.5">
                  Cue: {exercise.notes}
                </p>
              )}
            </div>
          ))}
        </div>
      </section>

      {/* Floating Action Button: Assign to Client */}
      <div className="fixed bottom-20 left-1/2 -translate-x-1/2 w-full max-w-[370px] px-4 pointer-events-auto z-20">
        <button
          onClick={() => openAssignWorkout(workout.id)}
          className="w-full h-12 rounded-xl bg-black text-white dark:bg-white dark:text-black font-bold text-xs uppercase tracking-wider flex items-center justify-center gap-2 shadow-xl active:scale-[0.98] transition-transform"
        >
          <Send className="w-4 h-4 stroke-[2.2]" />
          <span>Assign to Client</span>
        </button>
      </div>
    </div>
  );
};

import React, { useState } from 'react';
import { 
  ChevronLeft, 
  Plus, 
  Trash2, 
  ArrowUp, 
  ArrowDown, 
  Save, 
  Dumbbell 
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { WorkoutFocus, ExerciseItem } from '../../types/atlas';
import { TopAppBar } from '../mobile/TopAppBar';

export const WorkoutEditorScreen: React.FC = () => {
  const { 
    closeCreateWorkout, 
    addWorkout, 
    theme,
    setSelectedWorkoutId 
  } = useAtlas();

  const isDark = theme === 'dark';

  const [title, setTitle] = useState('');
  const [focus, setFocus] = useState<WorkoutFocus>('Strength');
  const [durationMin, setDurationMin] = useState(60);
  const [targetRPE, setTargetRPE] = useState(8.0);
  const [description, setDescription] = useState('');

  const [exercises, setExercises] = useState<ExerciseItem[]>([
    {
      id: `ex-1`,
      name: 'Primary Compound Lift',
      sets: 4,
      reps: '5 reps',
      load: 'Target RPE 8',
      restSec: 150,
      notes: 'Focus on bar speed and stable brace.'
    },
    {
      id: `ex-2`,
      name: 'Secondary Unilateral Movement',
      sets: 3,
      reps: '8-10 reps',
      load: 'Moderate',
      restSec: 90,
      notes: 'Controlled eccentric tempo.'
    }
  ]);

  const handleAddExercise = () => {
    setExercises(prev => [
      ...prev,
      {
        id: `ex-${Date.now()}`,
        name: 'New Exercise',
        sets: 3,
        reps: '10 reps',
        load: 'Bodyweight',
        restSec: 60,
        notes: ''
      }
    ]);
  };

  const handleUpdateExercise = (id: string, updates: Partial<ExerciseItem>) => {
    setExercises(prev => prev.map(ex => ex.id === id ? { ...ex, ...updates } : ex));
  };

  const handleRemoveExercise = (id: string) => {
    if (exercises.length <= 1) return;
    setExercises(prev => prev.filter(ex => ex.id !== id));
  };

  const handleMove = (index: number, direction: 'up' | 'down') => {
    const newIdx = direction === 'up' ? index - 1 : index + 1;
    if (newIdx < 0 || newIdx >= exercises.length) return;
    const updated = [...exercises];
    const temp = updated[index];
    updated[index] = updated[newIdx];
    updated[newIdx] = temp;
    setExercises(updated);
  };

  const handleSave = (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim()) return;

    const newTemplate = addWorkout({
      title: title.trim(),
      focus,
      estimatedDurationMin: Number(durationMin),
      targetRPE: Number(targetRPE),
      description: description.trim() || `${focus} program created in ATLAS.`,
      exercises
    });

    setSelectedWorkoutId(newTemplate.id);
    closeCreateWorkout();
  };

  return (
    <div className="flex flex-col pb-28">
      <TopAppBar
        title="Create Workout"
        subtitle="Programming Template"
        showBack
        onBack={closeCreateWorkout}
      />

      <form onSubmit={handleSave} className="px-5 pt-4 space-y-4">
        {/* Title */}
        <div className="space-y-1">
          <label className="text-[11px] font-semibold text-[#777777] uppercase tracking-wider">
            Workout Title *
          </label>
          <input
            type="text"
            required
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            placeholder="e.g. Posterior Chain & Deadlift Density"
            className={`w-full p-2.5 text-xs font-semibold rounded-lg border bg-transparent focus:outline-none ${
              isDark ? 'border-[#2A2A2A] focus:border-white' : 'border-[#CCCCCC] focus:border-black'
            }`}
          />
        </div>

        {/* Focus Selector */}
        <div className="space-y-1">
          <label className="text-[11px] font-semibold text-[#777777] uppercase tracking-wider">
            Training Focus
          </label>
          <div className="grid grid-cols-4 gap-1.5">
            {(['Strength', 'Hypertrophy', 'Conditioning', 'Mobility'] as WorkoutFocus[]).map(f => (
              <button
                type="button"
                key={f}
                onClick={() => setFocus(f)}
                className={`py-2 px-1 text-[11px] font-semibold rounded-lg border transition-all text-center truncate ${
                  focus === f
                    ? isDark
                      ? 'bg-white text-black border-white'
                      : 'bg-black text-white border-black'
                    : isDark
                      ? 'bg-[#141414] border-[#222222] text-[#777777]'
                      : 'bg-[#F7F7F5] border-[#E3E3E0] text-[#666666]'
                }`}
              >
                {f}
              </button>
            ))}
          </div>
        </div>

        {/* Duration & Target RPE */}
        <div className="grid grid-cols-2 gap-3">
          <div className="space-y-1">
            <label className="text-[11px] font-semibold text-[#777777] uppercase tracking-wider">
              Duration (Minutes)
            </label>
            <input
              type="number"
              min="15"
              max="180"
              step="5"
              value={durationMin}
              onChange={(e) => setDurationMin(Number(e.target.value))}
              className={`w-full p-2.5 text-xs font-mono font-bold rounded-lg border bg-transparent focus:outline-none ${
                isDark ? 'border-[#2A2A2A] focus:border-white' : 'border-[#CCCCCC] focus:border-black'
              }`}
            />
          </div>

          <div className="space-y-1">
            <label className="text-[11px] font-semibold text-[#777777] uppercase tracking-wider">
              Target RPE (1-10)
            </label>
            <input
              type="number"
              min="5"
              max="10"
              step="0.5"
              value={targetRPE}
              onChange={(e) => setTargetRPE(Number(e.target.value))}
              className={`w-full p-2.5 text-xs font-mono font-bold rounded-lg border bg-transparent focus:outline-none ${
                isDark ? 'border-[#2A2A2A] focus:border-white' : 'border-[#CCCCCC] focus:border-black'
              }`}
            />
          </div>
        </div>

        {/* Description */}
        <div className="space-y-1">
          <label className="text-[11px] font-semibold text-[#777777] uppercase tracking-wider">
            Programming Intent / Description
          </label>
          <textarea
            rows={2}
            value={description}
            onChange={(e) => setDescription(e.target.value)}
            placeholder="High-threshold neural activation with eccentric hamstring volume..."
            className={`w-full p-2.5 text-xs rounded-lg border bg-transparent focus:outline-none ${
              isDark ? 'border-[#2A2A2A] focus:border-white' : 'border-[#CCCCCC] focus:border-black'
            }`}
          />
        </div>

        {/* Exercise Sequence Section */}
        <div className="pt-2 space-y-3">
          <div className="flex items-center justify-between">
            <h3 className="text-xs font-bold uppercase tracking-wider text-[#777777]">
              Exercises ({exercises.length})
            </h3>
            <button
              type="button"
              onClick={handleAddExercise}
              className="text-xs font-bold underline flex items-center gap-1"
            >
              <Plus className="w-3.5 h-3.5" />
              <span>Add Exercise</span>
            </button>
          </div>

          <div className="space-y-3">
            {exercises.map((exercise, index) => (
              <div
                key={exercise.id}
                className={`p-3.5 rounded-xl border space-y-2.5 ${
                  isDark ? 'bg-[#121212] border-[#222222]' : 'bg-[#FAFAFA] border-[#E5E5E2]'
                }`}
              >
                <div className="flex items-center justify-between gap-2">
                  <div className="flex items-center gap-2 flex-1">
                    <span className="w-5 h-5 rounded font-mono font-bold text-xs flex items-center justify-center bg-current/10">
                      {index + 1}
                    </span>
                    <input
                      type="text"
                      value={exercise.name}
                      onChange={(e) => handleUpdateExercise(exercise.id, { name: e.target.value })}
                      placeholder="Exercise Name"
                      className="font-bold text-xs bg-transparent border-b border-transparent focus:border-current focus:outline-none flex-1 truncate"
                    />
                  </div>

                  {/* Reordering & Delete Controls */}
                  <div className="flex items-center gap-1">
                    <button
                      type="button"
                      disabled={index === 0}
                      onClick={() => handleMove(index, 'up')}
                      className="p-1 text-[#777777] hover:text-white disabled:opacity-30"
                      title="Move Up"
                    >
                      <ArrowUp className="w-3.5 h-3.5" />
                    </button>
                    <button
                      type="button"
                      disabled={index === exercises.length - 1}
                      onClick={() => handleMove(index, 'down')}
                      className="p-1 text-[#777777] hover:text-white disabled:opacity-30"
                      title="Move Down"
                    >
                      <ArrowDown className="w-3.5 h-3.5" />
                    </button>
                    <button
                      type="button"
                      onClick={() => handleRemoveExercise(exercise.id)}
                      className="p-1 text-red-400 hover:text-red-500 disabled:opacity-30"
                      title="Remove Exercise"
                    >
                      <Trash2 className="w-3.5 h-3.5" />
                    </button>
                  </div>
                </div>

                {/* Exercise Parameters Inputs */}
                <div className="grid grid-cols-4 gap-2 text-xs">
                  <div>
                    <label className="text-[9px] uppercase text-[#777777] block">Sets</label>
                    <input
                      type="number"
                      min="1"
                      value={exercise.sets}
                      onChange={(e) => handleUpdateExercise(exercise.id, { sets: Number(e.target.value) })}
                      className={`w-full p-1.5 font-mono text-center rounded border bg-transparent focus:outline-none ${
                        isDark ? 'border-[#333333]' : 'border-[#CCCCCC]'
                      }`}
                    />
                  </div>
                  <div>
                    <label className="text-[9px] uppercase text-[#777777] block">Reps</label>
                    <input
                      type="text"
                      value={exercise.reps}
                      onChange={(e) => handleUpdateExercise(exercise.id, { reps: e.target.value })}
                      className={`w-full p-1.5 font-mono text-center rounded border bg-transparent focus:outline-none ${
                        isDark ? 'border-[#333333]' : 'border-[#CCCCCC]'
                      }`}
                    />
                  </div>
                  <div>
                    <label className="text-[9px] uppercase text-[#777777] block">Load</label>
                    <input
                      type="text"
                      value={exercise.load}
                      onChange={(e) => handleUpdateExercise(exercise.id, { load: e.target.value })}
                      className={`w-full p-1.5 font-mono text-center rounded border bg-transparent focus:outline-none ${
                        isDark ? 'border-[#333333]' : 'border-[#CCCCCC]'
                      }`}
                    />
                  </div>
                  <div>
                    <label className="text-[9px] uppercase text-[#777777] block">Rest (s)</label>
                    <input
                      type="number"
                      step="15"
                      value={exercise.restSec}
                      onChange={(e) => handleUpdateExercise(exercise.id, { restSec: Number(e.target.value) })}
                      className={`w-full p-1.5 font-mono text-center rounded border bg-transparent focus:outline-none ${
                        isDark ? 'border-[#333333]' : 'border-[#CCCCCC]'
                      }`}
                    />
                  </div>
                </div>

                <input
                  type="text"
                  value={exercise.notes || ''}
                  onChange={(e) => handleUpdateExercise(exercise.id, { notes: e.target.value })}
                  placeholder="Coaching cue / tempo instructions..."
                  className="w-full text-[11px] text-[#888888] bg-transparent focus:outline-none border-t border-current/5 pt-1"
                />
              </div>
            ))}
          </div>
        </div>

        {/* Submit Save Button */}
        <div className="pt-4">
          <button
            type="submit"
            className="w-full h-12 rounded-xl bg-black text-white dark:bg-white dark:text-black font-bold text-xs uppercase tracking-wider flex items-center justify-center gap-2 shadow-xl active:scale-[0.98] transition-transform"
          >
            <Save className="w-4 h-4" />
            <span>Save Workout Template</span>
          </button>
        </div>
      </form>
    </div>
  );
};

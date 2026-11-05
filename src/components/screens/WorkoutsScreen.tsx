import React, { useState, useMemo } from 'react';
import { 
  Search, 
  Plus, 
  Dumbbell, 
  ChevronRight, 
  Clock, 
  Flame, 
  Layers 
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { WorkoutFocus } from '../../types/atlas';

export const WorkoutsScreen: React.FC = () => {
  const { 
    workouts, 
    theme, 
    setSelectedWorkoutId, 
    openCreateWorkout 
  } = useAtlas();

  const isDark = theme === 'dark';
  const [searchQuery, setSearchQuery] = useState('');
  const [focusFilter, setFocusFilter] = useState<'all' | WorkoutFocus>('all');

  const filteredWorkouts = useMemo(() => {
    return workouts.filter((workout) => {
      const matchesSearch = 
        workout.title.toLowerCase().includes(searchQuery.toLowerCase()) ||
        workout.description.toLowerCase().includes(searchQuery.toLowerCase()) ||
        workout.exercises.some(e => e.name.toLowerCase().includes(searchQuery.toLowerCase()));

      const matchesFocus = focusFilter === 'all' || workout.focus === focusFilter;
      return matchesSearch && matchesFocus;
    });
  }, [workouts, searchQuery, focusFilter]);

  return (
    <div className="flex flex-col pb-24">
      {/* Top Header */}
      <section className="px-5 pt-4 pb-2">
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-xl font-bold tracking-tight">Workouts</h1>
            <p className="text-xs text-[#777777]">
              {workouts.length} Verified Programming Templates
            </p>
          </div>

          <button
            onClick={openCreateWorkout}
            className={`min-h-[40px] px-3 rounded-lg text-xs font-bold uppercase tracking-wider flex items-center gap-1.5 transition-transform active:scale-95 ${
              isDark
                ? 'bg-white text-black hover:bg-[#EFEFED]'
                : 'bg-black text-white hover:bg-[#222222]'
            }`}
          >
            <Plus className="w-3.5 h-3.5 stroke-[2.5]" />
            <span>Create</span>
          </button>
        </div>
      </section>

      {/* Search Input */}
      <section className="px-5 py-2">
        <div
          className={`flex items-center gap-2.5 px-3 py-2 rounded-xl border transition-colors ${
            isDark
              ? 'bg-[#141414] border-[#222222] text-white focus-within:border-white/40'
              : 'bg-[#F7F7F5] border-[#E3E3E0] text-[#0A0A0A] focus-within:border-black/40'
          }`}
        >
          <Search className="w-4 h-4 text-[#777777] shrink-0" />
          <input
            type="text"
            placeholder="Search exercises, templates, focus..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full bg-transparent text-xs focus:outline-none placeholder:text-[#777777]"
          />
          {searchQuery && (
            <button
              onClick={() => setSearchQuery('')}
              className="text-[11px] font-mono text-[#777777]"
            >
              Clear
            </button>
          )}
        </div>
      </section>

      {/* Focus Filters (Segmented) */}
      <section className="px-5 py-1">
        <div className="flex items-center gap-1.5 overflow-x-auto no-scrollbar">
          {(['all', 'Strength', 'Hypertrophy', 'Conditioning', 'Mobility'] as const).map(f => (
            <button
              key={f}
              onClick={() => setFocusFilter(f)}
              className={`px-3 py-1 rounded-md text-xs font-semibold whitespace-nowrap transition-colors ${
                focusFilter === f
                  ? isDark
                    ? 'bg-white text-black'
                    : 'bg-black text-white'
                  : isDark
                    ? 'text-[#777777] hover:text-white'
                    : 'text-[#666666] hover:text-black'
              }`}
            >
              {f === 'all' ? 'All Focuses' : f}
            </button>
          ))}
        </div>
      </section>

      {/* Workout Template List */}
      <section className="px-5 pt-3">
        {filteredWorkouts.length === 0 ? (
          <div
            className={`p-8 rounded-2xl border text-center my-4 ${
              isDark
                ? 'bg-[#111111] border-[#1F1F1F]'
                : 'bg-[#F7F7F5] border-[#E3E3E0]'
            }`}
          >
            <Dumbbell className="w-8 h-8 text-[#777777] mx-auto mb-2 opacity-50" />
            <h3 className="text-sm font-bold">No workout templates</h3>
            <p className="text-xs text-[#777777] mt-1 max-w-[200px] mx-auto">
              No matching workouts for "{searchQuery}".
            </p>
            <button
              onClick={openCreateWorkout}
              className="mt-3 text-xs font-semibold underline"
            >
              Build New Template
            </button>
          </div>
        ) : (
          <div className="space-y-2.5">
            {filteredWorkouts.map((workout) => (
              <div
                key={workout.id}
                onClick={() => setSelectedWorkoutId(workout.id)}
                className={`group p-4 rounded-xl border transition-all cursor-pointer active:scale-[0.99] ${
                  isDark
                    ? 'bg-[#111111] hover:bg-[#161616] border-[#1E1E1E]'
                    : 'bg-white hover:bg-[#F9F9F8] border-[#E8E8E5]'
                }`}
              >
                <div className="flex items-center justify-between mb-1.5">
                  <span
                    className={`text-[10px] font-mono uppercase tracking-wider px-2 py-0.5 rounded font-bold ${
                      isDark ? 'bg-white/10 text-white' : 'bg-black/10 text-black'
                    }`}
                  >
                    {workout.focus}
                  </span>

                  <div className="flex items-center gap-2 text-[11px] font-mono text-[#777777]">
                    <span className="flex items-center gap-1">
                      <Clock className="w-3 h-3" />
                      {workout.estimatedDurationMin}m
                    </span>
                    <span>·</span>
                    <span>RPE {workout.targetRPE}</span>
                  </div>
                </div>

                <div className="flex items-start justify-between gap-3">
                  <div>
                    <h3 className="text-sm font-bold tracking-tight">
                      {workout.title}
                    </h3>
                    <p className="text-xs text-[#777777] line-clamp-1 mt-0.5">
                      {workout.description}
                    </p>
                  </div>
                  <ChevronRight className="w-4 h-4 text-[#777777] shrink-0 mt-1 transition-transform group-hover:translate-x-0.5" />
                </div>

                {/* Exercises preview pills */}
                <div className="mt-3 pt-2.5 border-t border-current/5 flex items-center justify-between text-[11px] text-[#777777]">
                  <span className="flex items-center gap-1.5 font-medium">
                    <Layers className="w-3.5 h-3.5" />
                    {workout.exercises.length} Exercises
                  </span>
                  <span className="truncate max-w-[200px] text-right font-mono">
                    {workout.exercises.map(e => e.name.split(' ')[0]).slice(0, 3).join(', ')}...
                  </span>
                </div>
              </div>
            ))}
          </div>
        )}
      </section>
    </div>
  );
};

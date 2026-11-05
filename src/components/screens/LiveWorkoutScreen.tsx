import React, { useState, useEffect } from 'react';
import { 
  X, 
  Clock, 
  ChevronRight, 
  Plus, 
  Minus, 
  Check, 
  FastForward, 
  Flame, 
  AlertCircle,
  Timer
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';

export const LiveWorkoutScreen: React.FC = () => {
  const { 
    liveWorkout, 
    completeCurrentSet, 
    adjustRestTime, 
    skipRestTimer, 
    skipCurrentExercise, 
    endLiveWorkout,
    updateSetRepAndWeight,
    theme 
  } = useAtlas();

  const isDark = theme === 'dark';
  const [elapsedSeconds, setElapsedSeconds] = useState(0);
  const [showEndConfirm, setShowEndConfirm] = useState(false);

  // Elapsed workout timer
  useEffect(() => {
    if (!liveWorkout) return;
    const interval = setInterval(() => {
      const elapsed = Math.floor((Date.now() - liveWorkout.startTimeMs) / 1000);
      setElapsedSeconds(elapsed);
    }, 1000);
    return () => clearInterval(interval);
  }, [liveWorkout?.startTimeMs]);

  if (!liveWorkout) return null;

  const currentExercise = liveWorkout.exercises[liveWorkout.currentExerciseIndex];
  const nextExercise = liveWorkout.exercises[liveWorkout.currentExerciseIndex + 1];
  const totalExercises = liveWorkout.exercises.length;
  const progressPct = ((liveWorkout.currentExerciseIndex + (currentExercise.completedSets / currentExercise.targetSets)) / totalExercises) * 100;

  const formatTimer = (totalSec: number) => {
    const mins = Math.floor(totalSec / 60).toString().padStart(2, '0');
    const secs = (totalSec % 60).toString().padStart(2, '0');
    return `${mins}:${secs}`;
  };

  // -------------------------------------------------------------
  // REST COUNTDOWN OVERLAY (2:00 DEFAULT, ADJUSTABLE)
  // -------------------------------------------------------------
  if (liveWorkout.isRestActive) {
    const restPct = (liveWorkout.restSecondsRemaining / liveWorkout.restTotalSeconds) * 100;
    const circumference = 2 * Math.PI * 110;
    const strokeDashoffset = circumference - (restPct / 100) * circumference;

    return (
      <div className="absolute inset-0 z-50 flex flex-col justify-between p-6 select-none bg-black text-white animate-in fade-in duration-200">
        {/* Top Bar */}
        <div className="flex items-center justify-between pt-2">
          <div>
            <span className="text-[10px] font-mono tracking-widest uppercase text-[#888888]">
              Rest Interval
            </span>
            <h2 className="text-sm font-bold text-white">
              {liveWorkout.clientName} · {currentExercise.name}
            </h2>
          </div>

          <button
            onClick={() => setShowEndConfirm(true)}
            className="px-3 py-1.5 rounded-full text-xs font-semibold bg-[#1C1C1E] text-[#8E8E93] hover:text-white"
          >
            End
          </button>
        </div>

        {/* Center Circular Timer */}
        <div className="flex flex-col items-center justify-center my-auto">
          <div className="relative w-64 h-64 flex items-center justify-center">
            {/* SVG Progress Ring */}
            <svg className="w-full h-full -rotate-90">
              <circle
                cx="128"
                cy="128"
                r="110"
                stroke="#1C1C1E"
                strokeWidth="8"
                fill="none"
              />
              <circle
                cx="128"
                cy="128"
                r="110"
                stroke="#FFFFFF"
                strokeWidth="8"
                strokeDasharray={circumference}
                strokeDashoffset={strokeDashoffset}
                strokeLinecap="round"
                fill="none"
                className="transition-all duration-1000 ease-linear"
              />
            </svg>

            {/* Giant Tabular Numerals */}
            <div className="absolute flex flex-col items-center">
              <span className="text-5xl font-mono font-extrabold tracking-tight tabular-nums">
                {formatTimer(liveWorkout.restSecondsRemaining)}
              </span>
              <span className="text-xs uppercase tracking-widest text-[#888888] font-mono mt-1">
                Resting
              </span>
            </div>
          </div>

          {/* Next Up Preview */}
          <div className="mt-6 text-center max-w-[260px]">
            <span className="text-[10px] font-mono uppercase tracking-wider text-[#777777] block">
              Up Next
            </span>
            <p className="text-sm font-bold text-white truncate mt-0.5">
              {currentExercise.completedSets < currentExercise.targetSets
                ? `Set ${liveWorkout.currentSetIndex} of ${currentExercise.targetSets} · ${currentExercise.name}`
                : nextExercise
                  ? `Exercise ${liveWorkout.currentExerciseIndex + 2} · ${nextExercise.name}`
                  : 'Final Set of Session'}
            </p>
          </div>

          {/* Quick Time Adjusters */}
          <div className="flex items-center gap-3 mt-6">
            <button
              onClick={() => adjustRestTime(-30)}
              className="px-4 py-2 rounded-full text-xs font-mono font-bold bg-[#1C1C1E] text-white border border-[#2C2C2E] active:scale-95 transition-transform"
            >
              -30s
            </button>
            <button
              onClick={() => adjustRestTime(+30)}
              className="px-4 py-2 rounded-full text-xs font-mono font-bold bg-[#1C1C1E] text-white border border-[#2C2C2E] active:scale-95 transition-transform"
            >
              +30s
            </button>
          </div>
        </div>

        {/* Bottom Skip Action */}
        <div className="pb-4">
          <button
            onClick={skipRestTimer}
            className="w-full h-13 rounded-full bg-white text-black font-bold text-sm tracking-wide flex items-center justify-center gap-2 active:scale-98 transition-transform shadow-lg"
          >
            <span>Skip Rest & Resume</span>
            <ChevronRight className="w-4 h-4" />
          </button>
        </div>
      </div>
    );
  }

  // -------------------------------------------------------------
  // ACTIVE EXERCISE & SET EXECUTION VIEW
  // -------------------------------------------------------------
  return (
    <div
      className={`absolute inset-0 z-40 flex flex-col justify-between p-5 select-none ${
        isDark ? 'bg-black text-white' : 'bg-white text-black'
      }`}
    >
      {/* Top Header */}
      <div className="pt-2">
        <div className="flex items-center justify-between">
          <div>
            <h2 className="text-xs uppercase font-mono tracking-wider text-[#8E8E93]">
              {liveWorkout.clientName}
            </h2>
            <div className="flex items-center gap-1.5 text-xs font-mono font-bold mt-0.5">
              <Clock className="w-3.5 h-3.5 text-[#8E8E93]" />
              <span className="tabular-nums">{formatTimer(elapsedSeconds)}</span>
            </div>
          </div>

          <button
            onClick={() => setShowEndConfirm(true)}
            className={`px-3 py-1.5 rounded-full text-xs font-semibold border transition-colors ${
              isDark
                ? 'bg-[#1C1C1E] border-[#2C2C2E] text-[#8E8E93] hover:text-white'
                : 'bg-[#F2F2F7] border-[#E5E5EA] text-[#8E8E93] hover:text-black'
            }`}
          >
            End
          </button>
        </div>

        {/* Exercise Progress Bar */}
        <div className="mt-4">
          <div className="flex justify-between text-[11px] font-mono text-[#8E8E93] mb-1">
            <span>
              Exercise {liveWorkout.currentExerciseIndex + 1} of {totalExercises}
            </span>
            <span>{currentExercise.muscleGroup}</span>
          </div>
          <div className="w-full h-1.5 rounded-full bg-current/10 overflow-hidden">
            <div
              style={{ width: `${progressPct}%` }}
              className="h-full bg-current transition-all duration-300"
            />
          </div>
        </div>
      </div>

      {/* Main Exercise Card Area */}
      <div className="my-auto py-4 flex flex-col items-center text-center">
        <span className="text-[10px] font-mono uppercase tracking-widest text-[#8E8E93] px-2.5 py-1 rounded-full bg-current/5 border border-current/10 mb-2">
          Set {liveWorkout.currentSetIndex} of {currentExercise.targetSets}
        </span>

        {/* Huge Exercise Name */}
        <h1 className="text-2xl sm:text-3xl font-extrabold tracking-tight max-w-[320px] leading-tight">
          {currentExercise.name}
        </h1>

        {/* Set Circles Indicator */}
        <div className="flex items-center gap-2.5 mt-4">
          {Array.from({ length: currentExercise.targetSets }).map((_, i) => {
            const isCompleted = i < currentExercise.completedSets;
            const isCurrent = i === currentExercise.completedSets;

            return (
              <div
                key={i}
                className={`w-8 h-8 rounded-full flex items-center justify-center font-mono text-xs font-bold transition-all ${
                  isCompleted
                    ? 'bg-[#30D158] text-black font-extrabold shadow-sm'
                    : isCurrent
                      ? isDark
                        ? 'border-2 border-white text-white bg-white/10'
                        : 'border-2 border-black text-black bg-black/5'
                      : isDark
                        ? 'bg-[#1C1C1E] text-[#666666]'
                        : 'bg-[#E5E5EA] text-[#888888]'
                }`}
              >
                {isCompleted ? <Check className="w-4 h-4 stroke-[3]" /> : i + 1}
              </div>
            );
          })}
        </div>

        {/* Target Steppers: Weight & Reps */}
        <div className="grid grid-cols-2 gap-3 w-full max-w-[320px] mt-6">
          {/* Weight Stepper */}
          <div
            className={`p-3 rounded-2xl border flex flex-col items-center justify-between ${
              isDark ? 'bg-[#1C1C1E] border-[#2C2C2E]' : 'bg-[#F2F2F7] border-[#E5E5EA]'
            }`}
          >
            <span className="text-[10px] uppercase font-mono text-[#8E8E93]">Load</span>
            <span className="text-xl font-bold font-mono my-1 tabular-nums">
              {liveWorkout.currentWeightKg} kg
            </span>
            <div className="flex items-center gap-2 mt-1">
              <button
                onClick={() => updateSetRepAndWeight(Math.max(0, liveWorkout.currentWeightKg - 2.5), liveWorkout.currentReps)}
                className="w-8 h-8 rounded-full bg-current/10 flex items-center justify-center font-bold active:scale-90"
              >
                <Minus className="w-3.5 h-3.5" />
              </button>
              <button
                onClick={() => updateSetRepAndWeight(liveWorkout.currentWeightKg + 2.5, liveWorkout.currentReps)}
                className="w-8 h-8 rounded-full bg-current/10 flex items-center justify-center font-bold active:scale-90"
              >
                <Plus className="w-3.5 h-3.5" />
              </button>
            </div>
          </div>

          {/* Reps Stepper */}
          <div
            className={`p-3 rounded-2xl border flex flex-col items-center justify-between ${
              isDark ? 'bg-[#1C1C1E] border-[#2C2C2E]' : 'bg-[#F2F2F7] border-[#E5E5EA]'
            }`}
          >
            <span className="text-[10px] uppercase font-mono text-[#8E8E93]">Reps</span>
            <span className="text-xl font-bold font-mono my-1 tabular-nums">
              {liveWorkout.currentReps}
            </span>
            <div className="flex items-center gap-2 mt-1">
              <button
                onClick={() => updateSetRepAndWeight(liveWorkout.currentWeightKg, Math.max(1, liveWorkout.currentReps - 1))}
                className="w-8 h-8 rounded-full bg-current/10 flex items-center justify-center font-bold active:scale-90"
              >
                <Minus className="w-3.5 h-3.5" />
              </button>
              <button
                onClick={() => updateSetRepAndWeight(liveWorkout.currentWeightKg, liveWorkout.currentReps + 1)}
                className="w-8 h-8 rounded-full bg-current/10 flex items-center justify-center font-bold active:scale-90"
              >
                <Plus className="w-3.5 h-3.5" />
              </button>
            </div>
          </div>
        </div>
      </div>

      {/* Bottom Controls */}
      <div className="pb-3 space-y-2.5">
        {/* Complete Set Primary Button */}
        <button
          onClick={completeCurrentSet}
          className={`w-full h-14 rounded-full font-bold text-sm tracking-wide uppercase flex items-center justify-center gap-2 shadow-xl active:scale-[0.98] transition-transform ${
            isDark ? 'bg-white text-black' : 'bg-black text-white'
          }`}
        >
          <Check className="w-5 h-5 stroke-[2.5]" />
          <span>
            {currentExercise.completedSets + 1 >= currentExercise.targetSets &&
            liveWorkout.currentExerciseIndex === totalExercises - 1
              ? 'Finish Workout'
              : 'Complete Set'}
          </span>
        </button>

        {/* Skip Exercise Secondary Button */}
        <div className="flex justify-center">
          <button
            onClick={skipCurrentExercise}
            className="text-xs font-mono text-[#8E8E93] hover:text-current py-1 flex items-center gap-1"
          >
            <FastForward className="w-3.5 h-3.5" />
            <span>Skip Exercise</span>
          </button>
        </div>
      </div>

      {/* Confirmation Dialog on End */}
      {showEndConfirm && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/80 p-6">
          <div
            className={`w-full max-w-[320px] rounded-3xl p-5 border text-center ${
              isDark ? 'bg-[#1C1C1E] border-[#2C2C2E]' : 'bg-white border-[#E5E5EA]'
            }`}
          >
            <h3 className="text-base font-bold">End Session Early?</h3>
            <p className="text-xs text-[#8E8E93] mt-1.5 leading-relaxed">
              Progress will be saved to {liveWorkout.clientName}'s training history.
            </p>
            <div className="grid grid-cols-2 gap-2 mt-5">
              <button
                onClick={() => setShowEndConfirm(false)}
                className={`py-2.5 text-xs font-semibold rounded-full border ${
                  isDark ? 'border-[#333333] text-white' : 'border-[#CCCCCC] text-black'
                }`}
              >
                Resume
              </button>
              <button
                onClick={() => {
                  setShowEndConfirm(false);
                  endLiveWorkout(true);
                }}
                className="py-2.5 text-xs font-bold rounded-full bg-black text-white dark:bg-white dark:text-black"
              >
                End & Save
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

import React, { useEffect, useState } from 'react';
import { CheckCircle2 } from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import type { GymRecord } from '../../types/registration';

interface TrialWelcomeScreenProps {
  gym: GymRecord;
  onStartUsingAtlas: () => void;
}

const includedFeatures = [
  'Complete Admin Dashboard',
  'Complete Coach Dashboard',
  'Coach and client management',
  'Workout programs and appointment scheduling',
  'Session tracking and package management',
  'Payment records, revenue, and commissions',
];

const formatDate = (date: string): string =>
  new Date(date).toLocaleDateString(undefined, {
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  });

const remainingLabel = (milliseconds: number): string => {
  if (milliseconds <= 0) return 'TRIAL ENDED';
  const days = Math.floor(milliseconds / 86_400_000);
  if (days > 0) return `${days} ${days === 1 ? 'DAY' : 'DAYS'} LEFT`;
  const hours = Math.floor(milliseconds / 3_600_000);
  if (hours > 0) return `${hours} ${hours === 1 ? 'HOUR' : 'HOURS'} LEFT`;
  const minutes = Math.max(1, Math.ceil(milliseconds / 60_000));
  return `${minutes} MINUTES LEFT`;
};

export const TrialWelcomeScreen: React.FC<TrialWelcomeScreenProps> = ({
  gym,
  onStartUsingAtlas,
}) => {
  const { theme } = useAtlas();
  const isDark = theme === 'dark';
  const [now, setNow] = useState(() => Date.now());

  useEffect(() => {
    const interval = window.setInterval(() => setNow(Date.now()), 60_000);
    return () => window.clearInterval(interval);
  }, []);

  const start = Date.parse(gym.trialStartDate);
  const end = Date.parse(gym.trialEndDate);
  const duration = end - start;
  const progress = duration > 0
    ? Math.max(0, Math.min(1, (now - start) / duration))
    : 1;
  const remaining = Math.max(0, end - now);

  return (
    <div className={`min-h-full px-5 py-8 ${isDark ? 'bg-[#0A0A0A] text-white' : 'bg-white text-black'}`}>
      <div className="mx-auto max-w-[500px]">
        <div className={`mx-auto flex h-14 w-14 items-center justify-center rounded-2xl text-2xl font-black ${
          isDark ? 'bg-white text-black' : 'bg-black text-white'
        }`}>
          A
        </div>
        <p className="mt-3 text-center font-mono text-lg font-black tracking-[0.3em]">ATLAS</p>
        <h1 className="mt-7 text-center text-xl font-bold">Welcome to Atlas</h1>
        <h2 className="mt-1 text-center text-2xl font-black tracking-tight">{gym.gymName}</h2>

        <section className={`mt-6 rounded-2xl border p-5 ${
          isDark ? 'border-[#2C2C2E] bg-[#1C1C1E]' : 'border-[#E5E5EA] bg-[#F2F2F7]'
        }`}>
          <p className="text-center text-[11px] font-bold uppercase tracking-widest text-[#8E8E93]">
            Your 7-day free trial
          </p>
          <p className="mt-2 text-center text-2xl font-black">{remainingLabel(remaining)}</p>
          <div className="mt-4 h-1.5 overflow-hidden rounded-full bg-current/10" role="progressbar" aria-valuenow={Math.round(progress * 100)} aria-valuemin={0} aria-valuemax={100}>
            <div className="h-full bg-current transition-[width] duration-300" style={{ width: `${progress * 100}%` }} />
          </div>
          <dl className="mt-4 space-y-2 text-xs">
            <div className="flex items-center justify-between gap-3">
              <dt className="text-[#8E8E93]">Trial starts</dt>
              <dd className="text-right font-semibold">{formatDate(gym.trialStartDate)}</dd>
            </div>
            <div className="flex items-center justify-between gap-3">
              <dt className="text-[#8E8E93]">Trial expires</dt>
              <dd className="text-right font-semibold">{formatDate(gym.trialEndDate)}</dd>
            </div>
          </dl>
        </section>

        <section className="mt-6">
          <h3 className="text-sm font-bold">Everything included during your trial</h3>
          <ul className="mt-2 space-y-2">
            {includedFeatures.map((feature) => (
              <li key={feature} className="flex items-start gap-2 text-xs">
                <CheckCircle2 className="mt-0.5 h-4 w-4 shrink-0 text-[#8E8E93]" />
                <span>{feature}</span>
              </li>
            ))}
          </ul>
        </section>

        <button
          type="button"
          onClick={onStartUsingAtlas}
          className={`mt-7 w-full rounded-full px-4 py-3.5 text-xs font-black uppercase tracking-wider ${
            isDark ? 'bg-white text-black' : 'bg-black text-white'
          }`}
        >
          Start Using Atlas
        </button>
        <p className="mt-3 text-center text-[10px] text-[#8E8E93]">
          No payment is required to start your trial.
        </p>
      </div>
    </div>
  );
};

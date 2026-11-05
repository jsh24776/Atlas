import React, { useState } from 'react';
import { ChevronRight, Lock, Mail } from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { GymRegistrationScreen } from './GymRegistrationScreen';

export const LoginScreen: React.FC = () => {
  const { theme, login } = useAtlas();
  const isDark = theme === 'dark';
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [registrationOpen, setRegistrationOpen] = useState(false);

  const handleSubmit = async (event: React.FormEvent) => {
    event.preventDefault();
    if (isSubmitting) return;
    setIsSubmitting(true);
    setError(null);
    try {
      const success = await login(email, password);
      if (!success) setError('Email or password is incorrect.');
    } catch (loginError) {
      setError(
        loginError instanceof Error
          ? loginError.message
          : 'Unable to verify this local demo account.',
      );
    } finally {
      setIsSubmitting(false);
    }
  };

  if (registrationOpen) {
    return (
      <GymRegistrationScreen
        onCancel={() => setRegistrationOpen(false)}
      />
    );
  }

  return (
    <div className={`min-h-full flex flex-col justify-between px-6 py-8 ${isDark ? 'bg-[#0A0A0A] text-white' : 'bg-[#FFFFFF] text-[#0A0A0A]'}`}>
      <div className="space-y-6">
        <div className="flex flex-col items-center pt-4">
          <div className={`w-14 h-14 rounded-2xl flex items-center justify-center font-black text-2xl tracking-tight ${
            isDark ? 'bg-white text-black' : 'bg-black text-white'
          }`}>
            A
          </div>
          <h1 className="mt-3 text-2xl font-black tracking-[0.2em] font-mono">
            ATLAS
          </h1>
          <p className="text-xs uppercase tracking-widest text-[#8E8E93] mt-1 font-semibold">
            Gym & Athletic Performance
          </p>
        </div>

        <form onSubmit={handleSubmit} className="space-y-3">
          <div>
            <label htmlFor="login-email" className="block text-[11px] font-bold uppercase tracking-wider text-[#8E8E93] mb-1.5 px-1">
              Email address
            </label>
            <div className={`flex items-center gap-2.5 px-3 py-2.5 rounded-xl border ${
              isDark ? 'bg-[#1C1C1E] border-[#2C2C2E]' : 'bg-[#F2F2F7] border-[#E5E5EA]'
            }`}>
              <Mail className="w-4 h-4 text-[#8E8E93] shrink-0" />
              <input
                id="login-email"
                type="email"
                autoComplete="email"
                value={email}
                onChange={(event) => setEmail(event.target.value)}
                className="bg-transparent text-xs w-full focus:outline-none"
                placeholder="name@atlas-gym.com"
                required
              />
            </div>
          </div>

          <div>
            <label htmlFor="login-password" className="block text-[11px] font-bold uppercase tracking-wider text-[#8E8E93] mb-1.5 px-1">
              Password
            </label>
            <div className={`flex items-center gap-2.5 px-3 py-2.5 rounded-xl border ${
              isDark ? 'bg-[#1C1C1E] border-[#2C2C2E]' : 'bg-[#F2F2F7] border-[#E5E5EA]'
            }`}>
              <Lock className="w-4 h-4 text-[#8E8E93] shrink-0" />
              <input
                id="login-password"
                type="password"
                autoComplete="current-password"
                value={password}
                onChange={(event) => setPassword(event.target.value)}
                className="bg-transparent text-xs w-full focus:outline-none"
                placeholder="Password"
                required
              />
            </div>
          </div>

          {error && (
            <p role="alert" className="text-xs text-center text-[#8E8E93]">
              {error}
            </p>
          )}

          <div className="pt-2">
            <button
              type="submit"
              disabled={isSubmitting}
              className={`w-full py-3.5 px-4 rounded-full font-bold text-xs uppercase tracking-wider flex items-center justify-center gap-2 transition-transform active:scale-[0.98] disabled:opacity-60 ${
                isDark ? 'bg-white text-black hover:bg-neutral-200' : 'bg-black text-white hover:bg-neutral-800'
              }`}
            >
              <span>{isSubmitting ? 'Signing in…' : 'Sign In'}</span>
              <ChevronRight className="w-3.5 h-3.5 stroke-[2.5]" />
            </button>
          </div>
        </form>

        <button
          type="button"
          onClick={() => {
            setError(null);
            setRegistrationOpen(true);
          }}
          className="w-full py-3 rounded-full border border-current/20 text-xs font-bold uppercase tracking-wider"
        >
          Register a new gym
        </button>
        <p className="text-center text-[10px] text-[#8E8E93]">
          Frontend prototype only. No external authentication or payment processing.
        </p>
      </div>
    </div>
  );
};

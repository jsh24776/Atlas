import React, { useState } from 'react';
import { ArrowLeft, ImagePlus } from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import type { RegisterGymOwnerInput } from '../../types/registration';

interface GymRegistrationScreenProps {
  onCancel: () => void;
}

type RegistrationForm = Omit<RegisterGymOwnerInput, 'password'> & {
  password: string;
  confirmPassword: string;
};

const initialForm: RegistrationForm = {
  gymName: '',
  gymEmail: '',
  gymContactNumber: '',
  gymAddress: '',
  gymType: '',
  gymLogoDataUrl: undefined,
  ownerName: '',
  ownerEmail: '',
  ownerUsername: '',
  ownerContactNumber: '',
  password: '',
  confirmPassword: '',
};

export const GymRegistrationScreen: React.FC<GymRegistrationScreenProps> = ({
  onCancel,
}) => {
  const { theme, registerGymOwner } = useAtlas();
  const isDark = theme === 'dark';
  const [step, setStep] = useState(0);
  const [form, setForm] = useState(initialForm);
  const [error, setError] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState(false);

  const update = <K extends keyof RegistrationForm>(
    key: K,
    value: RegistrationForm[K],
  ) => setForm((current) => ({ ...current, [key]: value }));

  const chooseLogo = (event: React.ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0];
    event.target.value = '';
    if (!file) return;
    if (!file.type.startsWith('image/')) {
      setError('Choose an image file for the gym logo.');
      return;
    }
    if (file.size > 1024 * 1024) {
      setError('Gym logos must be no larger than 1 MB.');
      return;
    }
    const reader = new FileReader();
    reader.onerror = () => setError('Could not read the selected gym logo.');
    reader.onload = () => {
      if (typeof reader.result !== 'string') {
        setError('Could not read the selected gym logo.');
        return;
      }
      update('gymLogoDataUrl', reader.result);
      setError(null);
    };
    reader.readAsDataURL(file);
  };

  const handleGymStep = (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setError(null);
    setStep(1);
  };

  const handleOwnerStep = async (event: React.FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (isSubmitting) return;
    if (form.password !== form.confirmPassword) {
      setError('Passwords do not match.');
      return;
    }
    setIsSubmitting(true);
    setError(null);
    try {
      await registerGymOwner({
        gymName: form.gymName,
        gymEmail: form.gymEmail,
        gymContactNumber: form.gymContactNumber,
        gymAddress: form.gymAddress,
        gymType: form.gymType,
        gymLogoDataUrl: form.gymLogoDataUrl,
        ownerName: form.ownerName,
        ownerEmail: form.ownerEmail,
        ownerUsername: form.ownerUsername,
        ownerContactNumber: form.ownerContactNumber,
        password: form.password,
      });
    } catch (registrationError) {
      setError(
        registrationError instanceof Error
          ? registrationError.message
          : 'Could not save this gym registration.',
      );
      setIsSubmitting(false);
    }
  };

  const fieldClass = `w-full rounded-xl border px-3 py-2.5 text-xs outline-none focus:ring-1 ${
    isDark
      ? 'border-[#2C2C2E] bg-[#1C1C1E] text-white focus:ring-white'
      : 'border-[#E5E5EA] bg-[#F2F2F7] text-black focus:ring-black'
  }`;

  const labelClass = 'block px-1 mb-1.5 text-[10px] font-bold uppercase tracking-wider text-[#8E8E93]';
  const passwordStrength = [
    form.password.length >= 8,
    /[A-Z]/.test(form.password),
    /[0-9]/.test(form.password),
    /[^A-Za-z0-9]/.test(form.password),
  ].filter(Boolean).length;
  const strengthLabels = ['', 'Weak', 'Fair', 'Good', 'Strong'];

  return (
    <div className={`min-h-full px-5 py-5 ${isDark ? 'bg-[#0A0A0A] text-white' : 'bg-white text-black'}`}>
      <div className="mx-auto max-w-[440px]">
        <button
          type="button"
          onClick={step === 0 ? onCancel : () => {
            setStep(0);
            setError(null);
          }}
          className="mb-5 inline-flex items-center gap-1 text-xs font-semibold text-[#8E8E93]"
        >
          <ArrowLeft className="h-4 w-4" />
          {step === 0 ? 'Back to sign in' : 'Back to gym information'}
        </button>

        <div className="mb-5">
          <div className="mb-2 flex items-center justify-between text-[10px] font-bold uppercase tracking-wider text-[#8E8E93]">
            <span>Step {step + 1} of 2</span>
            <span>{step === 0 ? 'Gym information' : 'Owner account'}</span>
          </div>
          <div className="h-1 overflow-hidden rounded-full bg-current/10">
            <div
              className="h-full bg-current transition-[width] duration-200"
              style={{ width: step === 0 ? '50%' : '100%' }}
            />
          </div>
        </div>

        <h1 className="mb-1 text-xl font-black tracking-tight">Register your gym</h1>
        <p className="mb-5 text-xs text-[#8E8E93]">
          Create a local Atlas demo account. No payment is needed to register.
        </p>

        {step === 0 ? (
          <form onSubmit={handleGymStep} className="space-y-3">
            <label className="block">
              <span className={labelClass}>Gym name *</span>
              <input className={fieldClass} value={form.gymName} onChange={(e) => update('gymName', e.target.value)} required />
            </label>
            <label className="block">
              <span className={labelClass}>Gym email address *</span>
              <input className={fieldClass} type="email" autoComplete="email" value={form.gymEmail} onChange={(e) => update('gymEmail', e.target.value)} required />
            </label>
            <label className="block">
              <span className={labelClass}>Gym contact number *</span>
              <input className={fieldClass} type="tel" value={form.gymContactNumber} onChange={(e) => update('gymContactNumber', e.target.value)} required />
            </label>
            <label className="block">
              <span className={labelClass}>Gym address *</span>
              <textarea className={fieldClass} rows={2} value={form.gymAddress} onChange={(e) => update('gymAddress', e.target.value)} required />
            </label>
            <label className="block">
              <span className={labelClass}>Gym type (optional)</span>
              <input className={fieldClass} value={form.gymType} onChange={(e) => update('gymType', e.target.value)} />
            </label>
            <label className={`flex cursor-pointer items-center justify-center gap-2 rounded-xl border border-dashed px-3 py-3 text-xs font-semibold ${
              isDark ? 'border-[#444] text-[#B8B8B8]' : 'border-[#C9C9C9] text-[#555]'
            }`}>
              {form.gymLogoDataUrl ? (
                <img src={form.gymLogoDataUrl} alt="Gym logo preview" className="h-8 w-8 rounded-full object-cover" />
              ) : (
                <ImagePlus className="h-4 w-4" />
              )}
              {form.gymLogoDataUrl ? 'Change optional logo' : 'Upload optional gym logo'}
              <input type="file" accept="image/*" className="hidden" onChange={chooseLogo} />
            </label>
            <button type="submit" className="w-full rounded-full bg-white px-4 py-3 text-xs font-black uppercase tracking-wider text-black dark:bg-white">
              Continue
            </button>
          </form>
        ) : (
          <form onSubmit={handleOwnerStep} className="space-y-3">
            <label className="block">
              <span className={labelClass}>Owner full name *</span>
              <input className={fieldClass} autoComplete="name" value={form.ownerName} onChange={(e) => update('ownerName', e.target.value)} required />
            </label>
            <label className="block">
              <span className={labelClass}>Owner email address *</span>
              <input className={fieldClass} type="email" autoComplete="email" value={form.ownerEmail} onChange={(e) => update('ownerEmail', e.target.value)} required />
            </label>
            <label className="block">
              <span className={labelClass}>Owner contact number *</span>
              <input className={fieldClass} type="tel" value={form.ownerContactNumber} onChange={(e) => update('ownerContactNumber', e.target.value)} required />
            </label>
            <label className="block">
              <span className={labelClass}>Username (optional)</span>
              <input className={fieldClass} autoComplete="username" value={form.ownerUsername} onChange={(e) => update('ownerUsername', e.target.value)} />
            </label>
            <label className="block">
              <span className={labelClass}>Password (8 characters minimum) *</span>
              <input className={fieldClass} type="password" autoComplete="new-password" minLength={8} value={form.password} onChange={(e) => update('password', e.target.value)} required />
            </label>
            {form.password && (
              <div className="flex items-center gap-1.5" aria-live="polite">
                <span className="mr-auto text-[11px] text-[#8E8E93]">
                  Password strength: {strengthLabels[passwordStrength]}
                </span>
                {[0, 1, 2, 3].map((index) => (
                  <span
                    key={index}
                    className={`h-1 w-6 rounded-full ${
                      index < passwordStrength ? 'bg-current' : 'bg-current/10'
                    }`}
                  />
                ))}
              </div>
            )}
            <label className="block">
              <span className={labelClass}>Confirm password *</span>
              <input className={fieldClass} type="password" autoComplete="new-password" value={form.confirmPassword} onChange={(e) => update('confirmPassword', e.target.value)} required />
            </label>
            {error && <p role="alert" className="text-xs font-medium text-[#8E8E93]">{error}</p>}
            <button type="submit" disabled={isSubmitting} className="w-full rounded-full bg-white px-4 py-3 text-xs font-black uppercase tracking-wider text-black disabled:opacity-60">
              {isSubmitting ? 'Creating account…' : 'Create gym owner account'}
            </button>
          </form>
        )}

        {error && step === 0 && (
          <p role="alert" className="mt-3 text-xs font-medium text-[#8E8E93]">{error}</p>
        )}
      </div>
    </div>
  );
};

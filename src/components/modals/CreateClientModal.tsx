import React, { useState } from 'react';
import { 
  X, 
  User, 
  Mail, 
  Phone, 
  Target, 
  Check, 
  Scale, 
  Percent, 
  FileText 
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { ExperienceLevel, ClientStatus } from '../../types/atlas';

export const CreateClientModal: React.FC = () => {
  const { 
    isCreateClientOpen, 
    closeCreateClient, 
    addClient, 
    setSelectedClientId, 
    theme 
  } = useAtlas();

  const isDark = theme === 'dark';

  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [phone, setPhone] = useState('');
  const [goal, setGoal] = useState('');
  const [experience, setExperience] = useState<ExperienceLevel>('Intermediate');
  const [status, setStatus] = useState<ClientStatus>('active');
  const [initialWeight, setInitialWeight] = useState('');
  const [initialBodyFat, setInitialBodyFat] = useState('');
  const [coachingNotes, setCoachingNotes] = useState('');
  const [restrictions, setRestrictions] = useState('');

  if (!isCreateClientOpen) return null;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) return;

    const newClient = addClient({
      name: name.trim(),
      email: email.trim() || `${name.toLowerCase().replace(/\s+/g, '.')}@client.com`,
      phone: phone.trim() || '+1 (415) 555-0199',
      goal: goal.trim() || 'Strength & Athletic Performance',
      experience,
      status,
      initialWeight: initialWeight ? Number(initialWeight) : undefined,
      initialBodyFat: initialBodyFat ? Number(initialBodyFat) : undefined,
      coachingNotes: coachingNotes.trim(),
      restrictions: restrictions.trim() || undefined
    });

    setSelectedClientId(newClient.id);
    closeCreateClient();
  };

  return (
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-black/70 backdrop-blur-xs select-none">
      <div 
        className="absolute inset-0" 
        onClick={closeCreateClient} 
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
              Add New Client
            </h2>
            <p className="text-[11px] text-[#777777]">
              Athlete onboarding & initial profile
            </p>
          </div>

          <button
            onClick={closeCreateClient}
            className="p-1.5 rounded-full hover:bg-current/10 text-[#777777]"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="space-y-3.5">
          {/* Full Name */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Athlete Full Name *
            </label>
            <input
              type="text"
              required
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="e.g. Cameron Hayes"
              className={`w-full p-2.5 text-xs font-semibold rounded-xl border bg-transparent focus:outline-none ${
                isDark ? 'border-[#262626] focus:border-white' : 'border-[#CCCCCC] focus:border-black'
              }`}
            />
          </div>

          {/* Email & Phone */}
          <div className="grid grid-cols-2 gap-3">
            <div className="space-y-1">
              <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
                Email Address
              </label>
              <input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="athlete@email.com"
                className={`w-full p-2 text-xs rounded-xl border bg-transparent focus:outline-none ${
                  isDark ? 'border-[#262626]' : 'border-[#CCCCCC]'
                }`}
              />
            </div>

            <div className="space-y-1">
              <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
                Phone Number
              </label>
              <input
                type="tel"
                value={phone}
                onChange={(e) => setPhone(e.target.value)}
                placeholder="+1 (415) 555-0123"
                className={`w-full p-2 text-xs font-mono rounded-xl border bg-transparent focus:outline-none ${
                  isDark ? 'border-[#262626]' : 'border-[#CCCCCC]'
                }`}
              />
            </div>
          </div>

          {/* Primary Goal */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Primary Athletic Goal *
            </label>
            <input
              type="text"
              required
              value={goal}
              onChange={(e) => setGoal(e.target.value)}
              placeholder="e.g. Hypertrophy & Deadlift Lockout Power"
              className={`w-full p-2.5 text-xs font-medium rounded-xl border bg-transparent focus:outline-none ${
                isDark ? 'border-[#262626] focus:border-white' : 'border-[#CCCCCC] focus:border-black'
              }`}
            />
          </div>

          {/* Experience Level */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Experience Level
            </label>
            <div className="grid grid-cols-4 gap-1.5">
              {(['Beginner', 'Intermediate', 'Advanced', 'Elite'] as ExperienceLevel[]).map(lvl => (
                <button
                  type="button"
                  key={lvl}
                  onClick={() => setExperience(lvl)}
                  className={`py-1.5 text-[10px] font-semibold rounded-lg border text-center transition-all ${
                    experience === lvl
                      ? isDark
                        ? 'bg-white text-black border-white font-bold'
                        : 'bg-black text-white border-black font-bold'
                      : isDark
                        ? 'bg-[#141414] border-[#222222] text-[#777777]'
                        : 'bg-[#F7F7F5] border-[#E3E3E0] text-[#666666]'
                  }`}
                >
                  {lvl}
                </button>
              ))}
            </div>
          </div>

          {/* Baseline Weight & Body Fat */}
          <div className="grid grid-cols-2 gap-3">
            <div className="space-y-1">
              <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
                Baseline Weight (kg)
              </label>
              <input
                type="number"
                step="0.1"
                value={initialWeight}
                onChange={(e) => setInitialWeight(e.target.value)}
                placeholder="75.0"
                className={`w-full p-2 text-xs font-mono font-bold rounded-xl border bg-transparent focus:outline-none ${
                  isDark ? 'border-[#262626]' : 'border-[#CCCCCC]'
                }`}
              />
            </div>

            <div className="space-y-1">
              <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
                Baseline Body Fat %
              </label>
              <input
                type="number"
                step="0.1"
                value={initialBodyFat}
                onChange={(e) => setInitialBodyFat(e.target.value)}
                placeholder="16.5"
                className={`w-full p-2 text-xs font-mono font-bold rounded-xl border bg-transparent focus:outline-none ${
                  isDark ? 'border-[#262626]' : 'border-[#CCCCCC]'
                }`}
              />
            </div>
          </div>

          {/* Coaching Notes & Injuries */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Initial Coaching Notes & Biomechanical Cues
            </label>
            <textarea
              rows={2}
              value={coachingNotes}
              onChange={(e) => setCoachingNotes(e.target.value)}
              placeholder="Hip mobility considerations, squat stance adjustments..."
              className={`w-full p-2.5 text-xs rounded-xl border bg-transparent focus:outline-none ${
                isDark ? 'border-[#262626]' : 'border-[#CCCCCC]'
              }`}
            />
          </div>

          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Medical Considerations / Restrictions
            </label>
            <input
              type="text"
              value={restrictions}
              onChange={(e) => setRestrictions(e.target.value)}
              placeholder="e.g. Mild patellar tendon sensitivity"
              className={`w-full p-2 text-xs rounded-xl border bg-transparent focus:outline-none ${
                isDark ? 'border-[#262626]' : 'border-[#CCCCCC]'
              }`}
            />
          </div>

          {/* Submit Button */}
          <div className="pt-2">
            <button
              type="submit"
              className="w-full h-12 rounded-xl bg-black text-white dark:bg-white dark:text-black font-bold text-xs uppercase tracking-wider flex items-center justify-center gap-2 shadow-xl active:scale-[0.98] transition-transform"
            >
              <Check className="w-4 h-4 stroke-[2.5]" />
              <span>Save & Onboard Client</span>
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

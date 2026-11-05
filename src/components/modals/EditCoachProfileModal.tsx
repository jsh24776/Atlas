import React, { useState, useRef } from 'react';
import { X, Camera, Check, Upload, User, ShieldCheck } from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';

interface EditCoachProfileModalProps {
  isOpen: boolean;
  onClose: () => void;
}

export const EditCoachProfileModal: React.FC<EditCoachProfileModalProps> = ({
  isOpen,
  onClose,
}) => {
  const { coach, updateCoach, theme, showToast } = useAtlas();
  const isDark = theme === 'dark';

  const [name, setName] = useState(coach.name);
  const [title, setTitle] = useState(coach.title);
  const [bio, setBio] = useState(coach.bio);
  const [avatarPreview, setAvatarPreview] = useState(coach.avatarUrl);
  const fileInputRef = useRef<HTMLInputElement>(null);

  if (!isOpen) return null;

  const handleImageFileChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;

    if (!file.type.startsWith('image/')) {
      showToast('Please select a valid image file');
      return;
    }

    const reader = new FileReader();
    reader.onload = (event) => {
      const result = event.target?.result as string;
      if (result) {
        setAvatarPreview(result);
        showToast('Profile image selected');
      }
    };
    reader.readAsDataURL(file);
  };

  const handleSave = (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) return;

    updateCoach({
      name: name.trim(),
      title: title.trim() || coach.title,
      bio: bio.trim() || coach.bio,
      avatarUrl: avatarPreview,
    });

    showToast('Coach profile updated successfully');
    onClose();
  };

  return (
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-black/75 backdrop-blur-xs select-none">
      <div className="absolute inset-0" onClick={onClose} />

      <div
        className={`relative z-10 w-full max-w-[420px] rounded-t-3xl sm:rounded-3xl border p-5 max-h-[90vh] overflow-y-auto no-scrollbar shadow-2xl animate-in slide-in-from-bottom duration-200 ${
          isDark
            ? 'bg-[#0E0E0E] border-[#222222] text-white'
            : 'bg-white border-[#E3E3E0] text-[#0A0A0A]'
        }`}
      >
        {/* Top Header */}
        <div className="flex items-center justify-between pb-3 border-b border-current/10 mb-4">
          <div>
            <h2 className="text-base font-bold tracking-tight">
              Edit Coach Profile
            </h2>
            <p className="text-[11px] text-[#777777]">
              Update your name, photo, and coaching dossier
            </p>
          </div>

          <button
            onClick={onClose}
            className="p-1.5 rounded-full hover:bg-current/10 text-[#777777]"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        <form onSubmit={handleSave} className="space-y-4">
          {/* Avatar Upload Area */}
          <div className="flex flex-col items-center justify-center py-2">
            <div className="relative group cursor-pointer" onClick={() => fileInputRef.current?.click()}>
              <div className="w-24 h-24 rounded-full overflow-hidden border-2 border-white/20 shadow-md bg-[#1C1C1E] flex items-center justify-center">
                {avatarPreview ? (
                  <img
                    src={avatarPreview}
                    alt={name}
                    className="w-full h-full object-cover grayscale contrast-125"
                  />
                ) : (
                  <span className="text-xl font-bold font-mono">
                    {name.split(' ').map(n => n[0]).join('').slice(0, 2)}
                  </span>
                )}
              </div>

              {/* Camera Badge */}
              <div className="absolute bottom-0 right-0 w-8 h-8 rounded-full bg-white text-black dark:bg-white dark:text-black flex items-center justify-center shadow-lg border border-black/10 active:scale-90 transition-transform">
                <Camera className="w-4 h-4 stroke-[2.2]" />
              </div>
            </div>

            <input
              ref={fileInputRef}
              type="file"
              accept="image/*"
              className="hidden"
              onChange={handleImageFileChange}
            />

            <button
              type="button"
              onClick={() => fileInputRef.current?.click()}
              className="mt-2.5 text-xs font-semibold underline text-[#8E8E93] hover:text-current"
            >
              Upload Profile Picture
            </button>
          </div>

          {/* Coach Full Name */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Coach Name *
            </label>
            <input
              type="text"
              required
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="e.g. Alexander Vance"
              className={`w-full p-2.5 text-xs font-semibold rounded-xl border bg-transparent focus:outline-none ${
                isDark ? 'border-[#262626] focus:border-white' : 'border-[#CCCCCC] focus:border-black'
              }`}
            />
          </div>

          {/* Professional Specialty / Title */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Professional Title / Specialty
            </label>
            <input
              type="text"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="e.g. Head Performance Coach · CSCS"
              className={`w-full p-2.5 text-xs font-medium rounded-xl border bg-transparent focus:outline-none ${
                isDark ? 'border-[#262626] focus:border-white' : 'border-[#CCCCCC] focus:border-black'
              }`}
            />
          </div>

          {/* Coaching Bio */}
          <div className="space-y-1">
            <label className="text-[10px] font-bold uppercase tracking-wider text-[#777777]">
              Coaching Philosophy / Bio
            </label>
            <textarea
              rows={3}
              value={bio}
              onChange={(e) => setBio(e.target.value)}
              placeholder="Specializing in athletic posterior-chain development..."
              className={`w-full p-2.5 text-xs rounded-xl border bg-transparent focus:outline-none leading-relaxed ${
                isDark ? 'border-[#262626] focus:border-white' : 'border-[#CCCCCC] focus:border-black'
              }`}
            />
          </div>

          {/* Save Button */}
          <div className="pt-2">
            <button
              type="submit"
              className="w-full h-12 rounded-xl bg-black text-white dark:bg-white dark:text-black font-bold text-xs uppercase tracking-wider flex items-center justify-center gap-2 shadow-xl active:scale-[0.98] transition-transform"
            >
              <Check className="w-4 h-4 stroke-[2.5]" />
              <span>Save Changes</span>
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

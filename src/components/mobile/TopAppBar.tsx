import React from 'react';
import { ChevronLeft } from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';

interface TopAppBarProps {
  title: string;
  subtitle?: string;
  showBack?: boolean;
  onBack?: () => void;
  rightAction?: React.ReactNode;
}

export const TopAppBar: React.FC<TopAppBarProps> = ({
  title,
  subtitle,
  showBack = false,
  onBack,
  rightAction
}) => {
  const { theme, setSelectedClientId, setSelectedWorkoutId } = useAtlas();
  const isDark = theme === 'dark';

  const handleBack = () => {
    if (onBack) {
      onBack();
    } else {
      setSelectedClientId(null);
      setSelectedWorkoutId(null);
    }
  };

  return (
    <header
      className={`sticky top-0 z-20 w-full px-4 py-2.5 flex items-center justify-between border-b transition-colors select-none ${
        isDark
          ? 'bg-[#0A0A0A]/95 border-[#1A1A1A] text-white'
          : 'bg-[#FFFFFF]/95 border-[#EFEFED] text-[#0A0A0A]'
      } backdrop-blur-md`}
    >
      {/* Left Slot: Back or Monogram */}
      <div className="flex items-center min-w-[40px]">
        {showBack ? (
          <button
            onClick={handleBack}
            className={`min-h-[44px] min-w-[44px] -ml-2 flex items-center justify-center rounded-lg transition-colors active:scale-95 ${
              isDark ? 'hover:bg-[#191919] text-white' : 'hover:bg-[#EFEFED] text-[#0A0A0A]'
            }`}
            aria-label="Navigate back"
          >
            <ChevronLeft className="w-5 h-5 stroke-[2.2]" />
          </button>
        ) : (
          <div className="flex items-center gap-1.5">
            <div className="w-6 h-6 rounded bg-[#111111] dark:bg-white flex items-center justify-center text-white dark:text-black font-extrabold text-[11px] tracking-tight font-mono">
              A
            </div>
          </div>
        )}
      </div>

      {/* Center Slot: Title */}
      <div className="flex-1 text-center px-2">
        <h1 className="text-sm font-bold tracking-tight truncate leading-tight">
          {title}
        </h1>
        {subtitle && (
          <p className="text-[10px] text-[#777777] tracking-normal truncate">
            {subtitle}
          </p>
        )}
      </div>

      {/* Right Slot: Action */}
      <div className="flex items-center justify-end min-w-[40px]">
        {rightAction || <div className="w-6" />}
      </div>
    </header>
  );
};

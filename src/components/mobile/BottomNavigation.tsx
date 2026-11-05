import React from 'react';
import { Calendar, Users, Dumbbell, User, Clock } from 'lucide-react';
import { useAtlas, TabDestination } from '../../context/AtlasContext';

export const BottomNavigation: React.FC = () => {
  const { 
    activeTab, 
    setActiveTab, 
    setSelectedClientId, 
    setSelectedWorkoutId, 
    theme 
  } = useAtlas();

  const handleTabClick = (tab: TabDestination) => {
    // Clear sub-views when tapping root tab
    setSelectedClientId(null);
    setSelectedWorkoutId(null);
    setActiveTab(tab);
  };

  const navItems: { id: TabDestination; label: string; icon: React.FC<{ className?: string }> }[] = [
    { id: 'today', label: 'Today', icon: Clock },
    { id: 'schedule', label: 'Schedule', icon: Calendar },
    { id: 'clients', label: 'Clients', icon: Users },
    { id: 'workouts', label: 'Workouts', icon: Dumbbell },
    { id: 'profile', label: 'Profile', icon: User }
  ];

  const isDark = theme === 'dark';

  return (
    <nav
      aria-label="Bottom Navigation"
      className={`relative z-30 shrink-0 w-full border-t transition-colors duration-200 select-none ${
        isDark
          ? 'bg-[#0A0A0A] border-[#1E1E1E]'
          : 'bg-[#FFFFFF] border-[#E3E3E0]'
      }`}
    >
      <div className="grid grid-cols-5 items-center h-16 max-w-md mx-auto px-2">
        {navItems.map((item) => {
          const isActive = activeTab === item.id;
          const Icon = item.icon;

          return (
            <button
              key={item.id}
              onClick={() => handleTabClick(item.id)}
              className="group flex flex-col items-center justify-center h-full w-full py-1.5 focus:outline-none transition-transform active:scale-95"
            >
              <div
                className={`flex items-center justify-center w-8 h-7 rounded-md transition-all ${
                  isActive
                    ? isDark
                      ? 'text-white'
                      : 'text-[#0A0A0A]'
                    : isDark
                      ? 'text-[#777777] group-hover:text-[#999999]'
                      : 'text-[#999999] group-hover:text-[#555555]'
                }`}
              >
                <Icon
                  className={`w-5 h-5 transition-transform ${
                    isActive ? 'stroke-[2.4px]' : 'stroke-[1.8px]'
                  }`}
                />
              </div>
              <span
                className={`text-[11px] tracking-tight transition-colors ${
                  isActive
                    ? isDark
                      ? 'font-bold text-white'
                      : 'font-bold text-[#0A0A0A]'
                    : isDark
                      ? 'font-medium text-[#777777]'
                      : 'font-medium text-[#888888]'
                }`}
              >
                {item.label}
              </span>
              {/* Subtle active indicator bar */}
              <div
                className={`w-3.5 h-[2px] mt-1 rounded-full transition-all duration-200 ${
                  isActive
                    ? isDark
                      ? 'bg-white opacity-100'
                      : 'bg-[#0A0A0A] opacity-100'
                    : 'bg-transparent opacity-0'
                }`}
              />
            </button>
          );
        })}
      </div>
    </nav>
  );
};

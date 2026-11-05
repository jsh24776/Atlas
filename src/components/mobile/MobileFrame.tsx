import React, { useState, useEffect } from 'react';
import { 
  Wifi, 
  Battery, 
  Sun, 
  Moon, 
  Smartphone, 
  Maximize2, 
  Code2, 
  CheckCircle2 
} from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';
import { BottomNavigation } from './BottomNavigation';

interface MobileFrameProps {
  children: React.ReactNode;
}

export const MobileFrame: React.FC<MobileFrameProps> = ({ children }) => {
  const { 
    theme, 
    toggleTheme, 
    deviceFrameMode, 
    toggleDeviceFrameMode,
    openFlutterInspector,
    toastMessage,
    isLoggedIn,
    currentRole,
    logout
  } = useAtlas();

  const [currentTime, setCurrentTime] = useState<string>('09:41');

  useEffect(() => {
    const updateTime = () => {
      const now = new Date();
      const hours = now.getHours().toString().padStart(2, '0');
      const minutes = now.getMinutes().toString().padStart(2, '0');
      setCurrentTime(`${hours}:${minutes}`);
    };
    updateTime();
    const interval = setInterval(updateTime, 30000);
    return () => clearInterval(interval);
  }, []);

  const isDark = theme === 'dark';

  return (
    <div className="min-h-screen bg-[#070707] text-[#EFEFED] flex flex-col items-center justify-start py-0 md:py-6 selection:bg-white selection:text-black">
      {/* Top Tooling Header for Reviewers & Engineers */}
      <header className="w-full max-w-5xl px-4 py-2.5 mb-2 md:mb-4 flex flex-wrap items-center justify-between gap-3 border-b border-[#222222]/80 backdrop-blur-md">
        <div className="flex items-center gap-3">
          <div className="flex items-center gap-2">
            <span className="font-extrabold tracking-widest text-base text-white font-mono">
              ATLAS
            </span>
            <span className="text-xs text-[#777777] hidden sm:inline">
              · Mobile Coaching System
            </span>
          </div>
          <span className="text-[10px] font-mono tracking-wider uppercase px-2 py-0.5 rounded border border-[#333333] text-[#999999]">
            Flutter Prototype
          </span>
        </div>

        <div className="flex items-center gap-2">
          {/* Authenticated account and logout */}
          {isLoggedIn ? (
            <div className="flex items-center gap-1.5 bg-[#191919] border border-[#333333] rounded-md px-2 py-1 text-xs">
              <span className="w-1.5 h-1.5 rounded-full bg-[#30D158]" />
              <span className="font-semibold text-white capitalize text-[11px]">
                {currentRole === 'admin' ? 'Admin' : 'Coach'}
              </span>
              <button
                onClick={logout}
                className="text-[10px] text-red-400 hover:text-red-300 font-medium"
                title="Sign out of Atlas"
              >
                Sign Out
              </button>
            </div>
          ) : (
            <div className="flex items-center gap-1.5 bg-[#191919] border border-[#333333] rounded-md px-2 py-1 text-[11px] text-[#8E8E93]">
              <span className="w-1.5 h-1.5 rounded-full bg-amber-400" />
              <span>Signed Out</span>
            </div>
          )}

          {/* Direct Download .ZIP Button */}
          <a
            href="/atlas_flutter.zip"
            download="atlas_flutter.zip"
            className="flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-bold bg-white text-black hover:bg-[#EFEFED] transition-colors shadow-sm"
            title="Download full Flutter source code (.ZIP)"
          >
            <svg className="w-3.5 h-3.5 stroke-[2.5]" fill="none" viewBox="0 0 24 24" stroke="currentColor">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M4 16v1a3 3 0 003 3h10a3 3 0 003-3v-1m-4-4l-4 4m0 0l-4-4m4 4V4" />
            </svg>
            <span>Download .ZIP</span>
          </a>

          {/* Flutter Code & Tokens button */}
          <button
            onClick={openFlutterInspector}
            className="flex items-center gap-1.5 px-3 py-1.5 rounded-md text-xs font-medium bg-[#191919] hover:bg-[#252525] border border-[#333333] text-[#E3E3E0] transition-colors"
            title="Inspect Flutter Dart Tokens & Blueprint"
          >
            <Code2 className="w-3.5 h-3.5 text-white" />
            <span className="hidden sm:inline">Flutter Specs</span>
          </button>

          {/* Phone Frame Toggle */}
          <button
            onClick={toggleDeviceFrameMode}
            className="flex items-center gap-1.5 px-2.5 py-1.5 rounded-md text-xs font-medium bg-[#191919] hover:bg-[#252525] border border-[#333333] text-[#999999] hover:text-white transition-colors"
            title={deviceFrameMode ? "Switch to Fullscreen Viewport" : "Switch to Phone Frame View"}
          >
            {deviceFrameMode ? (
              <>
                <Maximize2 className="w-3.5 h-3.5" />
                <span className="hidden sm:inline">Expand</span>
              </>
            ) : (
              <>
                <Smartphone className="w-3.5 h-3.5" />
                <span className="hidden sm:inline">Phone Frame</span>
              </>
            )}
          </button>

          {/* Dark / Light Mode Switch */}
          <button
            onClick={toggleTheme}
            className="flex items-center gap-1.5 px-2.5 py-1.5 rounded-md text-xs font-medium bg-[#191919] hover:bg-[#252525] border border-[#333333] text-[#E3E3E0] transition-colors"
            title={`Switch to ${isDark ? 'Light' : 'Dark'} theme`}
          >
            {isDark ? (
              <>
                <Sun className="w-3.5 h-3.5 text-white" />
                <span className="hidden sm:inline">Light</span>
              </>
            ) : (
              <>
                <Moon className="w-3.5 h-3.5 text-white" />
                <span className="hidden sm:inline">Dark</span>
              </>
            )}
          </button>
        </div>
      </header>

      {/* Main Viewport Container */}
      <main className="w-full flex justify-center items-center px-0 md:px-4 flex-1">
        <div
          className={`relative transition-all duration-300 flex flex-col overflow-hidden ${
            deviceFrameMode
              ? 'w-full max-w-[390px] h-[844px] rounded-none sm:rounded-[48px] border-0 sm:border-[8px] sm:border-[#222222] shadow-[0_25px_60px_-15px_rgba(0,0,0,0.9)] ring-1 ring-white/10'
              : 'w-full max-w-lg h-[92vh] rounded-none sm:rounded-2xl border-0 sm:border border-[#2A2A2A] shadow-2xl'
          } ${
            isDark ? 'bg-[#0A0A0A] text-white' : 'bg-[#FFFFFF] text-[#0A0A0A]'
          }`}
        >
          {/* Native Smartphone Status Bar (Top Safe Area) */}
          <div
            className={`shrink-0 w-full px-7 pt-3.5 pb-1 flex items-center justify-between z-30 select-none ${
              isDark ? 'text-white' : 'text-[#0A0A0A]'
            }`}
          >
            {/* Clock */}
            <span className="text-[13px] font-semibold tracking-tight font-mono">
              {currentTime}
            </span>

            {/* Dynamic Island Pill */}
            {deviceFrameMode && (
              <div className="absolute left-1/2 -translate-x-1/2 top-2.5 w-24 h-[22px] bg-black rounded-full flex items-center justify-between px-2.5 shadow-inner border border-white/10">
                <div className="w-2.5 h-2.5 rounded-full bg-[#111111] border border-white/20" />
                <div className="w-2 h-2 rounded-full bg-[#00FF66]/70 animate-pulse" />
              </div>
            )}

            {/* Native Indicators */}
            <div className="flex items-center gap-1.5">
              {/* Cellular Bars */}
              <div className="flex items-end gap-[1.5px] h-3">
                <div className={`w-[2.5px] h-1.5 rounded-[0.5px] ${isDark ? 'bg-white' : 'bg-[#0A0A0A]'}`} />
                <div className={`w-[2.5px] h-2 rounded-[0.5px] ${isDark ? 'bg-white' : 'bg-[#0A0A0A]'}`} />
                <div className={`w-[2.5px] h-2.5 rounded-[0.5px] ${isDark ? 'bg-white' : 'bg-[#0A0A0A]'}`} />
                <div className={`w-[2.5px] h-3 rounded-[0.5px] ${isDark ? 'bg-white' : 'bg-[#0A0A0A]'}`} />
              </div>

              <Wifi className="w-3.5 h-3.5 stroke-[2.2]" />
              <div className="flex items-center gap-0.5">
                <Battery className="w-4 h-4 stroke-[2]" />
              </div>
            </div>
          </div>

          {/* Scrollable Application Content Area */}
          <div className="flex-1 w-full overflow-y-auto overflow-x-hidden touch-scroll relative">
            {children}
          </div>

          {/* Persistent Native Bottom Navigation (Coach role only) */}
          {isLoggedIn && currentRole === 'coach' && <BottomNavigation />}

          {/* Native Home Indicator Bar (Bottom Safe Area) */}
          <div
            className={`w-full h-5 flex items-center justify-center shrink-0 z-40 select-none ${
              isDark ? 'bg-[#0A0A0A]' : 'bg-[#FFFFFF]'
            }`}
          >
            <div
              className={`w-32 h-1 rounded-full transition-colors ${
                isDark ? 'bg-[#FFFFFF]/40' : 'bg-[#0A0A0A]/40'
              }`}
            />
          </div>

          {/* Global Toast Notification */}
          {toastMessage && (
            <div className="absolute top-12 left-1/2 -translate-x-1/2 z-50 flex items-center gap-2 px-3.5 py-2 rounded-full shadow-2xl border text-xs font-medium animate-in fade-in slide-in-from-top-2 duration-200 backdrop-blur-md bg-black/90 text-white border-white/20">
              <CheckCircle2 className="w-3.5 h-3.5 text-white" />
              <span>{toastMessage}</span>
            </div>
          )}
        </div>
      </main>
    </div>
  );
};

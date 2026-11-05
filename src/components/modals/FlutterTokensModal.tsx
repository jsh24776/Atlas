import React, { useState } from 'react';
import { X, Copy, Check, Code, Layers, Palette, Type } from 'lucide-react';
import { useAtlas } from '../../context/AtlasContext';

export const FlutterTokensModal: React.FC = () => {
  const { isFlutterInspectorOpen, closeFlutterInspector, theme, showToast } = useAtlas();
  const isDark = theme === 'dark';

  const [activeTab, setActiveTab] = useState<'tokens' | 'typography' | 'architecture' | 'ai_prompt'>('tokens');
  const [hasCopied, setHasCopied] = useState(false);

  if (!isFlutterInspectorOpen) return null;

  const flutterTokensDart = `// ATLAS Flutter Design Tokens Reference
// Clean Black & White Design System

import 'package:flutter/material.dart';

abstract final class AtlasColors {
  // Dark Theme Core
  static const Color primaryBlack = Color(0xFF0A0A0A);
  static const Color deepBlack = Color(0xFF111111);
  static const Color elevatedDark = Color(0xFF191919);
  static const Color borderDark = Color(0xFF222222);

  // Light Theme Core
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color offWhite = Color(0xFFF7F7F5);
  static const Color lightGray = Color(0xFFEFEFED);
  static const Color borderGray = Color(0xFFE3E3E0);

  // Semantic Typography
  static const Color secondaryText = Color(0xFF777777);
  static const Color mutedText = Color(0xFF999999);
}

abstract final class AtlasRadius {
  static const BorderRadius sm = BorderRadius.all(Radius.circular(8.0));
  static const BorderRadius md = BorderRadius.all(Radius.circular(12.0));
  static const BorderRadius lg = BorderRadius.all(Radius.circular(16.0));
  static const BorderRadius xl = BorderRadius.all(Radius.circular(24.0));
}

abstract final class AtlasSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
}`;

  const flutterTypographyDart = `// ATLAS Flutter Typography System
import 'package:flutter/material.dart';

abstract final class AtlasTypography {
  static const String fontFamily = 'PlusJakartaSans';
  static const String monoFamily = 'JetBrainsMono';

  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24.0,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    height: 1.2,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static const TextStyle metadata = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12.0,
    color: AtlasColors.secondaryText,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle statMono = TextStyle(
    fontFamily: monoFamily,
    fontSize: 20.0,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}`;

  const flutterArchitectureGuide = `// ATLAS Recommended Flutter Architecture
// State Management: Riverpod / BLoC / Signals

/*
Widget Tree:
Scaffold(
  backgroundColor: isDark ? AtlasColors.primaryBlack : AtlasColors.pureWhite,
  body: SafeArea(
    top: false, // Custom status bar with top padding
    child: IndexedStack(
      index: currentTab.index,
      children: const [
        TodayView(),      // CustomScrollView + SliverList
        ScheduleView(),   // Horizontal date carousel + Agenda
        ClientsView(),    // Search + Filter + ClientTile
        WorkoutsView(),   // WorkoutCard + ExerciseList
        ProfileView(),    // CoachProfile + SettingsList
      ],
    ),
  ),
  bottomNavigationBar: AtlasBottomNavigationBar(
    currentIndex: currentTab.index,
    onTap: (index) => ref.read(navProvider.notifier).setTab(index),
  ),
)
*/`;

  const aiMasterPrompt = `# SYSTEM PROMPT: ATLAS — PREMIUM FITNESS COACHING MOBILE APP (FLUTTER / REACT)
Act as an elite mobile product designer and senior Flutter engineer.
Design and build ATLAS, a high-fidelity mobile application for personal trainers, strength coaches, and performance directors.
Tagline: "Built for the work behind the results."
Aesthetic: Strict, high-contrast, timeless Black & White monochrome.

## 1. TYPOGRAPHY SYSTEM
- Primary Font: Plus Jakarta Sans (Weights: 400 Regular, 500 Medium, 600 SemiBold, 700 Bold, 800 ExtraBold)
  * Display Headline: 24pt, w800, tracking -0.5px
  * Screen Title: 18-20pt, w700, tracking -0.3px
  * Card Header / Subheading: 14pt, w700
  * Body Text: 13-14pt, w400-w500, line-height 1.5
  * Micro Label / Metadata: 10-11pt, w600, uppercase, tracking +0.5px
- Telemetry & Data Font: JetBrains Mono (Weights: 400, 500, 700, Tabular Figures enabled)
  * Daily Numbers / Stats: 20-24pt, w700, font-mono tabular-nums
  * Timestamps ("07:00", "09:41"): 12-13pt, w700, font-mono
  * Exercise Reps/Load ("165 kg", "RPE 8.5"): 11-12pt, w600, font-mono

## 2. COLOR PALETTE
- Primary Black: #0A0A0A (Canvas dark background)
- Deep Black: #111111 (Card surfaces, dark elevation 1)
- Elevated Dark: #191919 (Sheet & modal surfaces, dark elevation 2)
- Border Dark: #222222 (Hairline 1px borders)
- Pure White: #FFFFFF (Canvas light background & dark high-contrast accents)
- Off-White: #F7F7F5 (Light theme card surfaces)
- Light Gray: #EFEFED (Light theme segmented backgrounds)
- Border Gray: #E3E3E0 (Light theme hairline borders)
- Secondary Text: #777777
- Muted Text: #999999

## 3. CORE MOBILE NAVIGATION & SCREEN ARCHITECTURE
Use a persistent 5-destination bottom navigation bar (height: 64pt + bottom safe area):
1. TODAY DASHBOARD:
   - Header with greeting ("Good morning."), coach name, current date.
   - Daily KPI strip (Clients, Scheduled, Completed, Remaining) with big numbers & dividers.
   - Quick action shortcuts (Schedule, Add Client, Workout).
   - Chronological session timeline with subtle high-contrast border on the Next Session.
   - Tap session opens Session Detail Sheet with attendance buttons (Completed, In Progress, Upcoming, Cancelled) & notes.
2. SCHEDULE:
   - Horizontal date carousel showing 14 days (-2 to +11 days) with day abbreviation, date number, and session dot indicators.
   - "Today" shortcut button and Day/Week view switcher.
   - Real-time overlapping schedule conflict warning banner.
   - Chronological agenda timeline.
   - Floating Action Button to book New Session with duration pickers (45/60/75/90m).
3. CLIENTS & ATHLETE PROFILE:
   - Directory with instant search and status filter tabs (All, Active, On Hold, Archived).
   - Client rows showing initials avatar, full name, status, next appointment, and attendance rate.
   - Complete Client Profile screen with 4 tabs:
     * Overview: Next session, goals, adherence statistics, injury/medical restrictions alert.
     * History: Past sessions log with notes and outcomes.
     * Progress: Interactive historical weight trend chart and baseline-vs-latest body measurements table (chest, waist, hips, arms, body fat %).
     * Coaching Notes: Coach observations and interactive form to append new coaching cues.
4. WORKOUTS & BUILDER:
   - Template library with focus filters (Strength, Hypertrophy, Conditioning, Mobility).
   - Workout Detail View with exercise sequences, sets/reps/load/rest grid, and "Assign to Client" flow.
   - Full-screen Workout Editor to add, reorder (up/down), and customize exercises.
5. PROFILE & SETTINGS:
   - Coach bio, certifications (NSCA-CSCS, USAW-L2), performance stats (Athletes, Sessions, Rating).
   - Settings rows: Theme toggle (Light/Dark), Session reminders, Buffer intervals (10/15/20m), Default booking duration.
   - Flutter Design Tokens & Code inspector modal.

## 4. FLUTTER IMPLEMENTATION BLUEPRINT
- Main Container: Scaffold with backgroundColor reacting to ThemeMode.
- Scrollable Sections: CustomScrollView with SliverToBoxAdapter and SliverList.
- Sheets: showModalBottomSheet with isScrollControlled: true, shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))).
- Touch Targets: Minimum 44x44pt on all interactive elements.`;

  const copyToClipboard = (text: string) => {
    navigator.clipboard.writeText(text);
    setHasCopied(true);
    showToast("Copied to clipboard");
    setTimeout(() => setHasCopied(false), 2000);
  };

  const getActiveCode = () => {
    switch (activeTab) {
      case 'tokens': return flutterTokensDart;
      case 'typography': return flutterTypographyDart;
      case 'architecture': return flutterArchitectureGuide;
      case 'ai_prompt': return aiMasterPrompt;
    }
  };

  return (
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-black/75 backdrop-blur-xs select-none">
      <div 
        className="absolute inset-0" 
        onClick={closeFlutterInspector} 
      />

      <div
        className={`relative z-10 w-full max-w-[500px] rounded-t-3xl sm:rounded-3xl border p-5 max-h-[85vh] overflow-y-auto no-scrollbar shadow-2xl animate-in slide-in-from-bottom duration-200 ${
          isDark
            ? 'bg-[#0E0E0E] border-[#262626] text-white'
            : 'bg-white border-[#E3E3E0] text-[#0A0A0A]'
        }`}
      >
        <div className="flex items-center justify-between pb-3 border-b border-current/10 mb-3">
          <div>
            <div className="flex items-center gap-1.5">
              <span className="text-[10px] font-mono uppercase tracking-wider px-1.5 py-0.5 rounded bg-blue-500/10 text-blue-400 font-bold">
                Flutter
              </span>
              <h2 className="text-base font-bold tracking-tight">
                Design Reference & Dart Tokens
              </h2>
            </div>
            <p className="text-[11px] text-[#777777] mt-0.5">
              Production Flutter code tokens ready for copy-paste
            </p>
          </div>

          <button
            onClick={closeFlutterInspector}
            className="p-1.5 rounded-full hover:bg-current/10 text-[#777777]"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Tab Switcher */}
        <div className="flex items-center gap-1 border-b border-current/10 pb-2 mb-3">
          {[
            { id: 'tokens', label: 'Colors & Radii', icon: Palette },
            { id: 'typography', label: 'Typography', icon: Type },
            { id: 'architecture', label: 'Widget Blueprint', icon: Layers },
            { id: 'ai_prompt', label: 'AI Master Prompt', icon: Code }
          ].map(tab => {
            const Icon = tab.icon;
            return (
              <button
                key={tab.id}
                onClick={() => setActiveTab(tab.id as any)}
                className={`flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-semibold whitespace-nowrap transition-colors ${
                  activeTab === tab.id
                    ? isDark ? 'bg-white text-black' : 'bg-black text-white'
                    : 'text-[#777777] hover:text-current'
                }`}
              >
                <Icon className="w-3.5 h-3.5" />
                <span>{tab.label}</span>
              </button>
            );
          })}
        </div>

        {/* Code Viewport with Copy Button */}
        <div className="relative rounded-xl border border-white/10 bg-[#060606] p-3 text-xs font-mono overflow-x-auto text-[#E0E0E0] selection:bg-white selection:text-black">
          <div className="flex items-center justify-between pb-2 border-b border-white/10 mb-2">
            <span className="text-[10px] text-[#777777]">
              {activeTab === 'tokens' 
                ? 'lib/theme/atlas_colors.dart' 
                : activeTab === 'typography' 
                  ? 'lib/theme/atlas_typography.dart' 
                  : activeTab === 'architecture'
                    ? 'lib/app/atlas_scaffold.dart'
                    : 'ATLAS_AI_MASTER_PROMPT.md'}
            </span>
            <button
              onClick={() => copyToClipboard(getActiveCode())}
              className="flex items-center gap-1 px-2.5 py-1 rounded bg-[#1C1C1C] hover:bg-[#2A2A2A] text-white text-[10px] font-bold transition-colors"
            >
              {hasCopied ? <Check className="w-3 h-3 text-emerald-400" /> : <Copy className="w-3 h-3" />}
              <span>{hasCopied ? 'Copied' : 'Copy Dart'}</span>
            </button>
          </div>

          <pre className="text-[11px] leading-relaxed overflow-x-auto">
            {getActiveCode()}
          </pre>
        </div>

        <div className="mt-4 pt-3 border-t border-current/10 flex items-center justify-between text-xs">
          <a
            href="/atlas_flutter.zip"
            download="atlas_flutter.zip"
            className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-white text-black font-bold text-xs shadow-sm hover:bg-[#EAEAEA] active:scale-95 transition-transform"
          >
            <svg className="w-3.5 h-3.5 stroke-[2.5]" fill="none" viewBox="0 0 24 24" stroke="currentColor">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2.5" d="M4 16v1a3 3 0 003 3h10a3 3 0 003-3v-1m-4-4l-4 4m0 0l-4-4m4 4V4" />
            </svg>
            <span>Download atlas_flutter.zip</span>
          </a>

          <button
            onClick={() => copyToClipboard(getActiveCode())}
            className="font-bold underline text-current"
          >
            Copy snippet
          </button>
        </div>
      </div>
    </div>
  );
};

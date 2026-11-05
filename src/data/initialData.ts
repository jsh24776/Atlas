import { Client, Session, WorkoutTemplate, CoachProfile, AppPreferences } from '../types/atlas';

export const getIsoDate = (offsetDays: number = 0): string => {
  const d = new Date();
  d.setDate(d.getDate() + offsetDays);
  return d.toISOString().split('T')[0];
};

export const INITIAL_COACH: CoachProfile = {
  name: "Alexander Vance",
  title: "Head Performance Coach · CSCS",
  certifications: ["NSCA-CSCS", "USAW Level 2", "EXOS-XPS", "Precision Nutrition L1"],
  bio: "Specializing in athletic posterior-chain development, biomechanics restoration, and high-density strength progression for competitive athletes and executive lifters.",
  email: "alexander@atlas-coaching.com",
  phone: "+1 (415) 890-4420",
  avatarUrl: "/src/assets/images/coach_alexander_vance_1792766204712.jpg",
  activeClientsCount: 24,
  careerSessions: 1420,
  averageRating: 4.98
};

export const INITIAL_CLIENTS: Client[] = [
  {
    id: "client-1",
    name: "Marcus Vance",
    email: "marcus.vance@techcorp.io",
    phone: "+1 (415) 332-9011",
    status: "active",
    goal: "Sub-max Deadlift Peak & Powerlifting Total",
    experience: "Advanced",
    joinDate: "2025-04-12",
    coachingNotes: "Posterior chain specialist. Keep barbell velocity tracked. Left hip internal rotation restricted—prep with 90/90 hip flow before barbell loading.",
    restrictions: "Prior L5-S1 disc flareup in 2023. Strict neutral spine under axial loading.",
    stats: {
      attendanceRatePct: 98,
      totalSessions: 64,
      streakWeeks: 14
    },
    weightHistory: [
      { date: "2026-08-01", weightKg: 89.2 },
      { date: "2026-08-20", weightKg: 88.5 },
      { date: "2026-09-10", weightKg: 87.8 },
      { date: "2026-09-30", weightKg: 87.1 },
      { date: "2026-10-15", weightKg: 86.6 },
      { date: "2026-10-23", weightKg: 86.2 }
    ],
    measurements: [
      { date: "2026-08-01", chestCm: 108, waistCm: 86.5, hipsCm: 102, armsCm: 39.5, bodyFatPct: 15.8 },
      { date: "2026-09-15", chestCm: 109, waistCm: 84.0, hipsCm: 101.5, armsCm: 40.2, bodyFatPct: 14.1 },
      { date: "2026-10-20", chestCm: 110, waistCm: 82.5, hipsCm: 101, armsCm: 40.8, bodyFatPct: 12.9 }
    ]
  },
  {
    id: "client-2",
    name: "Elena Rostova",
    email: "e.rostova@designworks.co",
    phone: "+1 (415) 554-1882",
    status: "active",
    goal: "Olympic Weightlifting Snatch Transition & VO2 Engine",
    experience: "Elite",
    joinDate: "2025-01-18",
    coachingNotes: "Explosive triple extension. Very high work capacity. Monitor overhead shoulder fatigue during high-volume snatch complexes.",
    restrictions: "Minor right acromioclavicular sensitivity if pressing overhead without thoracic warmup.",
    stats: {
      attendanceRatePct: 95,
      totalSessions: 82,
      streakWeeks: 22
    },
    weightHistory: [
      { date: "2026-08-01", weightKg: 63.4 },
      { date: "2026-08-25", weightKg: 63.0 },
      { date: "2026-09-20", weightKg: 62.8 },
      { date: "2026-10-18", weightKg: 62.5 }
    ],
    measurements: [
      { date: "2026-08-01", chestCm: 90, waistCm: 68.0, hipsCm: 94.0, armsCm: 30.0, bodyFatPct: 18.2 },
      { date: "2026-10-18", chestCm: 91, waistCm: 66.5, hipsCm: 93.5, armsCm: 30.8, bodyFatPct: 16.5 }
    ]
  },
  {
    id: "client-3",
    name: "David Chen",
    email: "d.chen@apexcapital.com",
    phone: "+1 (415) 441-2099",
    status: "active",
    goal: "Body Recomposition & Core Biomechanical Alignment",
    experience: "Intermediate",
    joinDate: "2025-06-04",
    coachingNotes: "Frequent executive travel. Prioritizes 60-min dense time efficiency. Responds best to RPE 7-8 progressive volume.",
    restrictions: "Forward head posture and tight hip flexors from long flights.",
    stats: {
      attendanceRatePct: 92,
      totalSessions: 42,
      streakWeeks: 8
    },
    weightHistory: [
      { date: "2026-07-01", weightKg: 82.0 },
      { date: "2026-08-15", weightKg: 80.4 },
      { date: "2026-09-30", weightKg: 78.9 },
      { date: "2026-10-21", weightKg: 77.8 }
    ],
    measurements: [
      { date: "2026-07-01", chestCm: 98, waistCm: 89.0, hipsCm: 98.0, armsCm: 34.5, bodyFatPct: 21.0 },
      { date: "2026-10-21", chestCm: 101, waistCm: 82.0, hipsCm: 96.5, armsCm: 36.0, bodyFatPct: 16.8 }
    ]
  },
  {
    id: "client-4",
    name: "Sarah Jenkins",
    email: "sarah.j@biomedlabs.org",
    phone: "+1 (415) 991-8841",
    status: "active",
    goal: "Hyrox Pro Division Conditioning & Sled Pushing Power",
    experience: "Advanced",
    joinDate: "2025-03-10",
    coachingNotes: "Exceptional aerobic threshold. Preparing for Dallas Hyrox Open. Emphasize wall balls mechanics and wall-sit lactate tolerance.",
    restrictions: "None reported. Cleared for all max intensity training.",
    stats: {
      attendanceRatePct: 100,
      totalSessions: 58,
      streakWeeks: 19
    },
    weightHistory: [
      { date: "2026-08-01", weightKg: 67.2 },
      { date: "2026-09-12", weightKg: 66.8 },
      { date: "2026-10-22", weightKg: 66.4 }
    ],
    measurements: [
      { date: "2026-08-01", chestCm: 92, waistCm: 71.0, hipsCm: 96.0, armsCm: 31.0, bodyFatPct: 19.4 },
      { date: "2026-10-22", chestCm: 93, waistCm: 69.5, hipsCm: 95.5, armsCm: 32.0, bodyFatPct: 17.8 }
    ]
  },
  {
    id: "client-5",
    name: "Liam Thorne",
    email: "liam.thorne@ventures.net",
    phone: "+1 (415) 772-3344",
    status: "active",
    goal: "Hypertrophy Upper Body & Ankle Mobility Restoration",
    experience: "Intermediate",
    joinDate: "2025-08-14",
    coachingNotes: "Squat depth limited by right ankle dorsiflexion. Uses 0.5-inch heel elevation for front squats. Very consistent consistency.",
    restrictions: "Right ankle ligament sprain historical.",
    stats: {
      attendanceRatePct: 94,
      totalSessions: 28,
      streakWeeks: 10
    },
    weightHistory: [
      { date: "2026-08-15", weightKg: 79.5 },
      { date: "2026-09-15", weightKg: 80.8 },
      { date: "2026-10-20", weightKg: 81.6 }
    ],
    measurements: [
      { date: "2026-08-15", chestCm: 100, waistCm: 81.0, hipsCm: 97.0, armsCm: 36.2, bodyFatPct: 15.0 },
      { date: "2026-10-20", chestCm: 104, waistCm: 81.5, hipsCm: 98.0, armsCm: 38.0, bodyFatPct: 14.8 }
    ]
  },
  {
    id: "client-6",
    name: "Dr. Aris Thorne",
    email: "aris.thorne@stanfordmed.edu",
    phone: "+1 (415) 606-4491",
    status: "active",
    goal: "Spinal Health, Longevity & Grip Strength Biomarkers",
    experience: "Intermediate",
    joinDate: "2025-02-01",
    coachingNotes: "Orthopedic surgeon. Needs durable wrist and hand strength, posterior chain resilience for long operating room standing sessions.",
    restrictions: "Carpal tunnel precaution. Avoid aggressive wrist extension under heavy axial load.",
    stats: {
      attendanceRatePct: 88,
      totalSessions: 52,
      streakWeeks: 6
    },
    weightHistory: [
      { date: "2026-07-10", weightKg: 74.5 },
      { date: "2026-09-01", weightKg: 74.0 },
      { date: "2026-10-15", weightKg: 73.8 }
    ],
    measurements: [
      { date: "2026-07-10", chestCm: 96, waistCm: 83.0, hipsCm: 95.0, armsCm: 33.5, bodyFatPct: 17.5 },
      { date: "2026-10-15", chestCm: 97, waistCm: 80.5, hipsCm: 94.5, armsCm: 34.2, bodyFatPct: 15.9 }
    ]
  },
  {
    id: "client-7",
    name: "Maya Patel",
    email: "maya.patel@archstudio.design",
    phone: "+1 (415) 301-7890",
    status: "on_hold",
    goal: "Marathon Strength Base & Hamstring Tendon Durability",
    experience: "Intermediate",
    joinDate: "2025-05-20",
    coachingNotes: "Currently travelling abroad for Biennale architecture exhibit until Nov 12. Remote check-in scheduled.",
    restrictions: "Hamstring proximal tendinopathy monitoring.",
    stats: {
      attendanceRatePct: 86,
      totalSessions: 30,
      streakWeeks: 0
    },
    weightHistory: [
      { date: "2026-07-01", weightKg: 58.0 },
      { date: "2026-09-10", weightKg: 57.5 }
    ],
    measurements: [
      { date: "2026-07-01", chestCm: 84, waistCm: 65.0, hipsCm: 91.0, armsCm: 27.5, bodyFatPct: 18.0 }
    ]
  },
  {
    id: "client-8",
    name: "Julian Croft",
    email: "j.croft@croftmotors.com",
    phone: "+1 (415) 882-9900",
    status: "archived",
    goal: "Off-Season Rotational Power & Neck G-Force Conditioning",
    experience: "Advanced",
    joinDate: "2024-11-10",
    coachingNotes: "Formula Regional driver. Program concluded after championship season.",
    stats: {
      attendanceRatePct: 91,
      totalSessions: 74,
      streakWeeks: 0
    },
    weightHistory: [
      { date: "2025-11-01", weightKg: 69.5 },
      { date: "2026-04-10", weightKg: 68.8 }
    ],
    measurements: [
      { date: "2025-11-01", chestCm: 95, waistCm: 75.0, hipsCm: 93.0, armsCm: 33.0, bodyFatPct: 12.0 }
    ]
  }
];

export const INITIAL_WORKOUTS: WorkoutTemplate[] = [
  {
    id: "workout-1",
    title: "Posterior Chain & Deadlift Density",
    focus: "Strength",
    estimatedDurationMin: 60,
    targetRPE: 8.5,
    description: "High-threshold hinge progression paired with thoracic stabilizers and hamstring eccentric control.",
    exercises: [
      {
        id: "ex-1-1",
        name: "Conventional Barbell Deadlift",
        sets: 4,
        reps: "5 reps",
        load: "165 kg",
        restSec: 180,
        notes: "Strict pause 1 inch below knee on eccentric of rep 1."
      },
      {
        id: "ex-1-2",
        name: "Barbell Romanian Deadlift (RDL)",
        sets: 3,
        reps: "8 reps",
        load: "115 kg",
        restSec: 120,
        notes: "Load into hamstrings, neutral neck, 3 sec lowering."
      },
      {
        id: "ex-1-3",
        name: "Chest-Supported T-Bar Row",
        sets: 4,
        reps: "10 reps",
        load: "60 kg",
        restSec: 90,
        notes: "Peak contraction squeeze at scapula."
      },
      {
        id: "ex-1-4",
        name: "Nordic Hamstring Curls",
        sets: 3,
        reps: "6 reps",
        load: "Bodyweight",
        restSec: 90,
        notes: "Controlled eccentric with band assistance if needed."
      }
    ]
  },
  {
    id: "workout-2",
    title: "Upper Body Hypertrophy (Push/Pull)",
    focus: "Hypertrophy",
    estimatedDurationMin: 55,
    targetRPE: 8.0,
    description: "Mechanical tension focus on clavicular pectoralis, lats, and scapular upward rotators.",
    exercises: [
      {
        id: "ex-2-1",
        name: "Incline Barbell Bench Press (30°)",
        sets: 4,
        reps: "6-8 reps",
        load: "95 kg",
        restSec: 150,
        notes: "Drive through feet, tuck elbows 45 degrees."
      },
      {
        id: "ex-2-2",
        name: "Weighted Neutral-Grip Pull-Up",
        sets: 4,
        reps: "6 reps",
        load: "+16 kg",
        restSec: 120,
        notes: "Full dead hang to chin clearly over bar."
      },
      {
        id: "ex-2-3",
        name: "Standing Dual Cable Lateral Raise",
        sets: 3,
        reps: "12-15 reps",
        load: "12 kg / side",
        restSec: 60,
        notes: "Crossed cables behind body, leading with lateral deltoid."
      },
      {
        id: "ex-2-4",
        name: "Incline Dumbbell Overhead Tricep Extension",
        sets: 3,
        reps: "12 reps",
        load: "28 kg",
        restSec: 60,
        notes: "Maximum stretch in long head of triceps."
      }
    ]
  },
  {
    id: "workout-3",
    title: "Foundational Squat & Biomechanics",
    focus: "Strength",
    estimatedDurationMin: 65,
    targetRPE: 8.5,
    description: "Quad hypertrophy, adductor magnus recruitment, and pelvic control under deep knee flexion.",
    exercises: [
      {
        id: "ex-3-1",
        name: "Safety Bar Squat (SSB)",
        sets: 5,
        reps: "5 reps",
        load: "140 kg",
        restSec: 180,
        notes: "Focus on vertical torso integrity and depth check."
      },
      {
        id: "ex-3-2",
        name: "Bulgarian Split Squat (Dumbbell)",
        sets: 3,
        reps: "8 / leg",
        load: "32 kg / hand",
        restSec: 90,
        notes: "Slight forward torso lean to recruit gluteus medius."
      },
      {
        id: "ex-3-3",
        name: "Seated Leg Curl (Hypertrophy)",
        sets: 3,
        reps: "12 reps",
        load: "65 kg",
        restSec: 75,
        notes: "2-second eccentric phase."
      },
      {
        id: "ex-3-4",
        name: "Standing Tibialis Raise & Calf Raise Superset",
        sets: 3,
        reps: "15 + 15",
        load: "BW + 80 kg",
        restSec: 60,
        notes: "Ankle joint stability and deceleration reinforcement."
      }
    ]
  },
  {
    id: "workout-4",
    title: "Zone 2 Engine & Sled Lactate Clearance",
    focus: "Conditioning",
    estimatedDurationMin: 45,
    targetRPE: 7.5,
    description: "Aerobic cardiac output and functional glycolytic power without joint impact.",
    exercises: [
      {
        id: "ex-4-1",
        name: "Concept2 SkiErg Steady State (Zone 2)",
        sets: 1,
        reps: "15 min",
        load: "Damper 6",
        restSec: 120,
        notes: "Maintain HR between 132-142 BPM."
      },
      {
        id: "ex-4-2",
        name: "Turf Heavy Sled Push (Forward/Backward)",
        sets: 5,
        reps: "40 m",
        load: "120 kg",
        restSec: 90,
        notes: "High body lean, drive through forefoot."
      },
      {
        id: "ex-4-3",
        name: "Dual Kettlebell Farmer Carry",
        sets: 4,
        reps: "60 m",
        load: "32 kg / hand",
        restSec: 60,
        notes: "Tall spine, active shoulder packing, nasal breathing."
      }
    ]
  },
  {
    id: "workout-5",
    title: "Thoracic Mobility & Rotator Restoration",
    focus: "Mobility",
    estimatedDurationMin: 40,
    targetRPE: 5.5,
    description: "Corrective tissue restoration, glenohumeral capsule mobilization, and hip flexor decompressive sequencing.",
    exercises: [
      {
        id: "ex-5-1",
        name: "Thoracic Foam Roller Extension & Rotation",
        sets: 3,
        reps: "10 breaths",
        load: "Bodyweight",
        restSec: 30,
        notes: "Exhale fully into extension, keep ribcage down."
      },
      {
        id: "ex-5-2",
        name: "Copenhagen Side Plank",
        sets: 3,
        reps: "30 sec / side",
        load: "Bodyweight",
        restSec: 45,
        notes: "Activate adductors and deep obliques."
      },
      {
        id: "ex-5-3",
        name: "Prone Trap 3 Raise",
        sets: 3,
        reps: "12 reps",
        load: "4 kg",
        restSec: 45,
        notes: "Thumbs facing up at 45 degrees, no cervical shrugging."
      }
    ]
  }
];

export const generateInitialSessions = (): Session[] => {
  const today = getIsoDate(0);
  const yesterday = getIsoDate(-1);
  const tomorrow = getIsoDate(1);
  const inTwoDays = getIsoDate(2);
  const inThreeDays = getIsoDate(3);

  return [
    // Today's sessions
    {
      id: "sess-today-1",
      clientId: "client-1",
      clientName: "Marcus Vance",
      title: "Deadlift Density & Posterior Power",
      sessionType: "Strength & Conditioning",
      date: today,
      startTime: "07:00",
      durationMin: 60,
      status: "completed",
      workoutId: "workout-1",
      notes: "Crushed 165kg deadlift x 5. Left hip mobility noticeably smoother after 90/90 warmup.",
      location: "Platform 1"
    },
    {
      id: "sess-today-2",
      clientId: "client-2",
      clientName: "Elena Rostova",
      title: "Snatch Technique & Upper Hypertrophy",
      sessionType: "Olympic Lifting",
      date: today,
      startTime: "08:30",
      durationMin: 60,
      status: "completed",
      workoutId: "workout-2",
      notes: "Worked up to 58kg snatch double. High bar speed. Scapular engagement verified.",
      location: "Lifting Bay 2"
    },
    {
      id: "sess-today-3",
      clientId: "client-3",
      clientName: "David Chen",
      title: "Squat Mechanics & Core Alignment",
      sessionType: "Strength Coaching",
      date: today,
      startTime: "10:00",
      durationMin: 60,
      status: "completed",
      workoutId: "workout-3",
      notes: "Addressed forward knee cave with mini-band feedback. Squat depth hit parallel cleanly.",
      location: "Rack 3"
    },
    {
      id: "sess-today-4",
      clientId: "client-4",
      clientName: "Sarah Jenkins",
      title: "Hyrox Sled Pushing & Zone 2 Engine",
      sessionType: "Performance Conditioning",
      date: today,
      startTime: "14:00",
      durationMin: 60,
      status: "in_progress",
      workoutId: "workout-4",
      notes: "Targeting 40m sled push splits under 28 seconds. Heart rate recovery tracking.",
      location: "Turf Track"
    },
    {
      id: "sess-today-5",
      clientId: "client-5",
      clientName: "Liam Thorne",
      title: "Upper Push/Pull & Ankle Mobility",
      sessionType: "Hypertrophy Programming",
      date: today,
      startTime: "16:30",
      durationMin: 60,
      status: "upcoming",
      workoutId: "workout-2",
      notes: "Check right ankle dorsiflexion before setting up heel elevation drills.",
      location: "Platform 2"
    },
    {
      id: "sess-today-6",
      clientId: "client-6",
      clientName: "Dr. Aris Thorne",
      title: "Spinal Health & Posterior Durability",
      sessionType: "Longevity & Strength",
      date: today,
      startTime: "18:00",
      durationMin: 60,
      status: "upcoming",
      workoutId: "workout-5",
      notes: "Focus on neutral grip carries and Copenhagen planks for pelvic stability.",
      location: "Studio B"
    },

    // Yesterday's sessions
    {
      id: "sess-yest-1",
      clientId: "client-1",
      clientName: "Marcus Vance",
      title: "Squat Volume & Trunk Stability",
      sessionType: "Strength Coaching",
      date: yesterday,
      startTime: "07:30",
      durationMin: 60,
      status: "completed",
      workoutId: "workout-3",
      notes: "High bar squat 135kg x 5 sets. Good pelvic tilt control.",
      location: "Rack 1"
    },
    {
      id: "sess-yest-2",
      clientId: "client-4",
      clientName: "Sarah Jenkins",
      title: "Ergometer Intervals & Core",
      sessionType: "Conditioning",
      date: yesterday,
      startTime: "15:00",
      durationMin: 60,
      status: "completed",
      workoutId: "workout-4",
      notes: "Completed 8 x 500m row intervals. Split avg 1:52.4.",
      location: "Cardio Loft"
    },

    // Tomorrow's sessions
    {
      id: "sess-tomo-1",
      clientId: "client-2",
      clientName: "Elena Rostova",
      title: "Clean & Jerk Jerk Dip Drives",
      sessionType: "Olympic Lifting",
      date: tomorrow,
      startTime: "08:00",
      durationMin: 60,
      status: "upcoming",
      workoutId: "workout-1",
      notes: "Emphasize vertical dip and drive without dipping forward.",
      location: "Platform 1"
    },
    {
      id: "sess-tomo-2",
      clientId: "client-3",
      clientName: "David Chen",
      title: "Posterior Chain Restoration",
      sessionType: "Strength Coaching",
      date: tomorrow,
      startTime: "10:30",
      durationMin: 60,
      status: "upcoming",
      workoutId: "workout-1",
      notes: "Trap bar deadlift setup with elevated handles.",
      location: "Platform 3"
    },
    {
      id: "sess-tomo-3",
      clientId: "client-5",
      clientName: "Liam Thorne",
      title: "Quad Dominant Leg Day",
      sessionType: "Hypertrophy Programming",
      date: tomorrow,
      startTime: "17:00",
      durationMin: 60,
      status: "upcoming",
      workoutId: "workout-3",
      notes: "SSB squats with 10 degree heel wedge.",
      location: "Rack 2"
    },

    // In 2 Days
    {
      id: "sess-day2-1",
      clientId: "client-1",
      clientName: "Marcus Vance",
      title: "Bench Press Density & Upper Pull",
      sessionType: "Strength Coaching",
      date: inTwoDays,
      startTime: "07:00",
      durationMin: 60,
      status: "upcoming",
      workoutId: "workout-2",
      notes: "Heavy paused bench testing.",
      location: "Bench 1"
    },
    {
      id: "sess-day2-2",
      clientId: "client-6",
      clientName: "Dr. Aris Thorne",
      title: "Longevity Aerobic Engine & Mobility",
      sessionType: "Longevity & Strength",
      date: inTwoDays,
      startTime: "18:00",
      durationMin: 60,
      status: "upcoming",
      workoutId: "workout-5",
      notes: "Zone 2 cyclical protocol.",
      location: "Studio B"
    },

    // In 3 Days
    {
      id: "sess-day3-1",
      clientId: "client-4",
      clientName: "Sarah Jenkins",
      title: "Hyrox Simulation Race Day",
      sessionType: "Competition Simulation",
      date: inThreeDays,
      startTime: "09:00",
      durationMin: 90,
      status: "upcoming",
      workoutId: "workout-4",
      notes: "Full race simulation: 1km run, 1km ski, sled push, sled pull, burpees.",
      location: "Main Arena"
    }
  ];
};

export const INITIAL_PREFERENCES: AppPreferences = {
  bufferTimeMin: 15,
  defaultSessionMin: 60,
  notificationsEnabled: true,
  autoAttendanceReminder: true,
  workingHoursStart: "06:30",
  workingHoursEnd: "19:30"
};

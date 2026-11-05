const monthlyPrice = 999;

export const atlasMonthlyPlan = {
  id: 'atlas-monthly',
  name: 'ATLAS MONTHLY PLAN',
  price: monthlyPrice,
  interval: 'month',
  priceLabel: `₱${monthlyPrice} / month`,
  features: [
    'Complete Admin Dashboard',
    'Multiple Coach Accounts',
    'Client Management',
    'Workout Programs',
    'Appointment Scheduling',
    'Session Tracking',
    'Package Management',
    'Payment Records',
    'Revenue Reports',
    'Coach Commission Management',
    'Subscription Management',
  ],
} as const;

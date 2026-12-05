import '../utils/peso_formatter.dart';

abstract final class AtlasMonthlyPlan {
  static const id = 'atlas-monthly';
  static const name = 'ATLAS MONTHLY PLAN';
  static const price = 999;
  static const interval = 'month';
  static String get priceLabel => '${PesoFormatter.format(price)} / $interval';

  static const features = [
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
  ];
}

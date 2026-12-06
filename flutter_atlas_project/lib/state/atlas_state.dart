import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../data/appearance_storage.dart';
import '../firebase_firestore.dart';
import '../data/firestore_atlas_mappers.dart';
import '../data/repositories/client_progress_repository.dart';
import '../data/repositories/clients_repository.dart';
import '../data/repositories/commissions_repository.dart';
import '../data/repositories/gyms_repository.dart';
import '../data/repositories/packages_repository.dart';
import '../data/repositories/payments_repository.dart';
import '../data/repositories/schedules_repository.dart';
import '../data/repositories/subscription_payments_repository.dart';
import '../data/repositories/users_repository.dart';
import '../data/repositories/workout_programs_repository.dart';
import '../data/subscription_plan.dart';
import '../models/atlas_models.dart';
import '../models/firestore_models.dart';
import '../models/gym_account.dart';
import '../models/subscription_payment.dart';
import '../utils/firebase_error_mapper.dart';
import '../utils/bulk_schedule.dart';
import '../utils/schedule_ux.dart';
import '../utils/validators.dart';

part 'atlas_state_core.dart';
part 'atlas_state_auth.dart';
part 'atlas_state_gym.dart';
part 'atlas_state_metrics.dart';
part 'atlas_state_preferences.dart';
part 'atlas_state_coaches.dart';
part 'atlas_state_clients.dart';
part 'atlas_state_packages.dart';
part 'atlas_state_payments.dart';
part 'atlas_state_commissions.dart';
part 'atlas_state_sessions.dart';
part 'atlas_state_workouts.dart';

class AtlasState extends _AtlasStateCore
    with
        _AtlasStateAuth,
        _AtlasStateGym,
        _AtlasStateMetrics,
        _AtlasStateCoaches,
        _AtlasStatePreferences,
        _AtlasStateClients,
        _AtlasStatePackages,
        _AtlasStatePayments,
        _AtlasStateCommissions,
        _AtlasStateSessions,
        _AtlasStateWorkouts {
  AtlasState({super.auth, super.firestore});
}

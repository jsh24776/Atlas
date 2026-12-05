part of 'atlas_state.dart';

mixin _AtlasStateCoaches on _AtlasStateMetrics {
  // --- Admin Coach Actions ---
  Future<bool> addCoach(
    Coach coach, {
    required String temporaryPassword,
  }) async {
    final gymId = currentGymId;
    final normalizedEmail = coach.email.trim().toLowerCase();
    if (!_isValidCommissionRate(coach.commissionType, coach.commissionRate)) {
      throw ArgumentError.value(
        coach.commissionRate,
        'commissionRate',
        coach.commissionType == CommissionType.percentage
            ? 'Percentage commission must be between 0% and 100%.'
            : 'Fixed commission must be a nonnegative finite amount.',
      );
    }
    if (!isLoggedIn ||
        currentRole != UserRole.admin ||
        gymId == null ||
        coach.name.trim().isEmpty ||
        normalizedEmail.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail) ||
        temporaryPassword.trim().length < 8 ||
        coaches.any(
          (existing) =>
              existing.email.toLowerCase() == normalizedEmail ||
              existing.id == coach.id,
        )) {
      return false;
    }

    try {
      // Use a second Firebase app because creating a coach in the primary Auth
      // instance would replace the administrator's signed-in account.
      final secondary =
          Firebase.apps.where((app) => app.name == 'secondary').firstOrNull ??
              await Firebase.initializeApp(
                name: 'secondary',
                options: Firebase.app().options,
              );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondary);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: temporaryPassword,
      );
      final uid = credential.user?.uid;
      if (uid == null) {
        throw StateError('Firebase did not return a coach user.');
      }
      await secondaryAuth.signOut();
      final persistedCoach = coach.copyWith(id: uid, email: normalizedEmail);
      final coachDocument = coachToUserDocument(
        coach: persistedCoach,
        gymId: gymId,
        uid: uid,
        passwordChangeRequired: true,
      );
      try {
        await _usersRepository.create(coachDocument);
      } on FirebaseException catch (firstError, firstStack) {
        debugPrint('Coach profile write failed; retrying once: $firstError');
        debugPrint('$firstStack');
        try {
          await _usersRepository.create(coachDocument);
        } on FirebaseException catch (retryError, retryStack) {
          debugPrint('Coach profile retry failed: $retryError');
          debugPrint('$retryStack');
          throw AtlasAppException(
            'The coach sign-in was created, but the coach profile could not be saved. '
            'The coach cannot sign in yet. Contact support with error code ${retryError.code}.',
            code: retryError.code,
          );
        }
      }
    } on FirebaseAuthException catch (error, stack) {
      if (error.code == 'email-already-in-use') {
        FirebaseErrorMapper.map(error, stackTrace: stack);
        return false;
      }
      throw AtlasAppException(
        FirebaseErrorMapper.map(error, stackTrace: stack),
        code: error.code,
      );
    }
    notifyListeners();
    return true;
  }

  Future<void> toggleCoachActive(String coachId) async {
    final index = coaches.indexWhere((c) => c.id == coachId);
    if (index != -1) {
      final current = coaches[index];
      final profile = await _usersRepository.get(coachId);
      if (profile == null) return;
      final updated = AtlasUserDocument(
        id: profile.id,
        name: profile.name,
        email: profile.email,
        phone: profile.phone,
        role: profile.role,
        gymId: profile.gymId,
        isActive: !current.isActive,
        commissionRate: profile.commissionRate,
        photoUrl: profile.photoUrl,
        createdAt: profile.createdAt,
        appData: profile.appData,
      );
      await _usersRepository.update(updated);
      coaches[index] = current.copyWith(isActive: updated.isActive);
      notifyListeners();
    }
  }

  Future<void> updateAdminCoachDetails({
    required String coachId,
    required String name,
    required String phone,
    required String specialty,
    required double commissionRate,
  }) async {
    if (currentRole != UserRole.admin || currentGymId == null) {
      throw StateError('Only a gym administrator can edit coach details.');
    }
    final nameError = AtlasValidators.fullName(name);
    final phoneError = AtlasValidators.phone(phone);
    if (nameError != null || phoneError != null) {
      throw ArgumentError(nameError ?? phoneError!);
    }
    final index = coaches.indexWhere((item) => item.id == coachId);
    if (index < 0) throw StateError('The coach profile could not be found.');
    final commissionType = coaches[index].commissionType;
    if (!_isValidCommissionRate(commissionType, commissionRate)) {
      throw ArgumentError.value(
        commissionRate,
        'commissionRate',
        commissionType == CommissionType.percentage
            ? 'Percentage commission must be between 0% and 100%.'
            : 'Fixed commission must be a nonnegative finite amount.',
      );
    }
    final profile = await _usersRepository.get(coachId);
    if (profile == null ||
        profile.gymId != currentGymId ||
        profile.role != 'coach') {
      throw StateError('The coach profile could not be found in this gym.');
    }
    final current = coaches[index];
    final updated = current.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      specialty: specialty.trim(),
      commissionRate: commissionRate,
    );
    final updatedProfile = AtlasUserDocument(
      id: profile.id,
      name: updated.name,
      email: profile.email,
      phone: updated.phone,
      role: profile.role,
      gymId: profile.gymId,
      isActive: profile.isActive,
      commissionRate: updated.commissionRate,
      photoUrl: profile.photoUrl,
      createdAt: profile.createdAt,
      appData: {
        ...profile.appData,
        'coachSpecialty': updated.specialty,
        'commissionType': updated.commissionType.name,
      },
    );
    await _usersRepository.update(updatedProfile);
    coaches[index] = updated;
    notifyListeners();
  }

  Future<void> updateAdminProfile({
    required String name,
    required String phone,
  }) async {
    final profile = currentUserDocument;
    if (currentRole != UserRole.admin || profile == null) {
      throw StateError(
          'Only a signed-in gym administrator can edit this profile.');
    }
    final nameError = AtlasValidators.fullName(name);
    final phoneError = AtlasValidators.phone(phone);
    if (nameError != null || phoneError != null) {
      throw ArgumentError(nameError ?? phoneError);
    }
    final updated = AtlasUserDocument(
      id: profile.id,
      name: name.trim(),
      email: profile.email.trim().toLowerCase(),
      phone: phone.trim(),
      role: profile.role,
      gymId: profile.gymId,
      isActive: profile.isActive,
      commissionRate: profile.commissionRate,
      photoUrl: profile.photoUrl,
      createdAt: profile.createdAt,
      appData: profile.appData,
    );
    await _usersRepository.update(updated);
    currentUserDocument = updated;
    notifyListeners();
  }

  Future<void> updateCoachProfile({
    required String name,
    required String specialty,
    required String phone,
    String? avatarUrl,
    String? photoBase64,
  }) async {
    if (currentRole != UserRole.coach || currentUserDocument == null) {
      throw StateError('Only a signed-in coach can update this profile.');
    }
    final nameError = AtlasValidators.fullName(name);
    final phoneError = AtlasValidators.phone(phone);
    if (nameError != null || phoneError != null) {
      throw ArgumentError(nameError ?? phoneError);
    }
    final coach = activeCoach;
    final updatedCoach = coach.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      specialty: specialty.trim(),
      avatarUrl: avatarUrl,
      clearAvatarUrl: avatarUrl == null,
      photoBase64: photoBase64,
      clearPhotoBase64: photoBase64 == null,
    );
    final profile = currentUserDocument!;
    final updatedProfile = AtlasUserDocument(
      id: profile.id,
      name: updatedCoach.name,
      email: profile.email,
      phone: updatedCoach.phone,
      role: profile.role,
      gymId: profile.gymId,
      isActive: profile.isActive,
      commissionRate: profile.commissionRate,
      photoUrl: null,
      createdAt: profile.createdAt,
      appData: {
        ...profile.appData,
        'coachSpecialty': updatedCoach.specialty,
        'photoBase64': updatedCoach.photoBase64,
      },
    );
    await _usersRepository.update(updatedProfile);
    currentUserDocument = updatedProfile;
    final index = coaches.indexWhere((c) => c.id == coach.id);
    if (index != -1) coaches[index] = updatedCoach;
    notifyListeners();
  }
}

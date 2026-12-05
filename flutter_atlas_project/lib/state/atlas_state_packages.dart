part of 'atlas_state.dart';

mixin _AtlasStatePackages on _AtlasStateCore {
  Future<void> addPackage(SessionPackage package) async {
    final gymId = currentGymId;
    if (gymId == null || currentRole != UserRole.admin) {
      throw StateError('Only a gym administrator can manage packages.');
    }
    _validateSessionPackage(package);
    await _packagesRepository.create(packageToDocument(package, gymId));
  }

  Future<void> togglePackageActive(String packageId) async {
    if (currentRole != UserRole.admin) {
      throw StateError('Only a gym administrator can manage packages.');
    }
    final index = packages.indexWhere((p) => p.id == packageId);
    if (index == -1) {
      throw StateError('The package could not be found.');
    }
    final gymId = currentGymId;
    if (gymId == null) {
      throw StateError('The current gym could not be identified.');
    }
    final current = packages[index];
    final updatedPackage = SessionPackage(
      id: current.id,
      title: current.title,
      totalSessions: current.totalSessions,
      price: current.price,
      description: current.description,
      isActive: !current.isActive,
    );
    await _packagesRepository.update(
      packageToDocument(updatedPackage, gymId),
    );
    packages[index] = updatedPackage;
    notifyListeners();
  }

  /// Optional demo data seeding. Never called during initialization or sign-up.
  Future<void> seedDemoData() async {
    if (currentRole != UserRole.admin || currentGymId == null) {
      throw StateError('Sign in as a gym administrator to seed demo data.');
    }
    if (packages.isNotEmpty) return;
    const demoPackages = <SessionPackage>[
      SessionPackage(
        id: 'demo_pkg_5',
        title: '5-Session Starter Pack',
        totalSessions: 5,
        price: 450,
        description: 'Introductory training package.',
      ),
      SessionPackage(
        id: 'demo_pkg_10',
        title: '10-Session Core Pack',
        totalSessions: 10,
        price: 800,
        description: 'A periodized training block.',
      ),
    ];
    for (final package in demoPackages) {
      await _packagesRepository.create(
        packageToDocument(package, currentGymId!),
        id: package.id,
      );
    }
  }
}

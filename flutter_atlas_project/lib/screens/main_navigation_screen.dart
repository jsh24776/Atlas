import 'package:flutter/material.dart';
import '../state/atlas_state.dart';
import '../widgets/apple_bottom_nav_bar.dart';
import 'today_screen.dart';
import 'schedule_screen.dart';
import 'clients_screen.dart';
import 'workouts_screen.dart';
import 'profile_screen.dart';
import 'client_detail_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final AtlasState state;

  const MainNavigationScreen({super.key, required this.state});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        return Scaffold(
          extendBody: true,
          body: IndexedStack(
            index: _currentIndex,
            children: [
              TodayScreen(
                state: widget.state,
                onOpenClientDetail: (id) {
                  final client = widget.state.clients
                      .where((c) => c.id == id)
                      .firstOrNull;
                  if (client == null) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ClientDetailScreen(
                          client: client, state: widget.state),
                    ),
                  );
                },
              ),
              ScheduleScreen(state: widget.state),
              ClientsScreen(state: widget.state),
              WorkoutsScreen(state: widget.state),
              ProfileScreen(state: widget.state),
            ],
          ),
          bottomNavigationBar: AppleFrostedBottomBar(
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
          ),
        );
      },
    );
  }
}

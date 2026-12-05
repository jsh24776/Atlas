import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/atlas_models.dart';
import '../state/atlas_state.dart';

class GymPerformanceCsv {
  static String build(AtlasState state, {DateTime? generatedAt}) {
    final rows = <List<String>>[
      ['Section', 'Metric', 'Name', 'Status', 'Value', 'Details'],
      [
        'Summary',
        'Generated at',
        '',
        '',
        (generatedAt ?? DateTime.now()).toIso8601String(),
        '',
      ],
      [
        'Summary',
        'Gross collected',
        '',
        '',
        _formatPeso(state.totalRecordedRevenue),
        ''
      ],
      ['Summary', 'Active clients', '', '', '${state.activeClientsCount}', ''],
      [
        'Summary',
        'Remaining sessions',
        '',
        '',
        '${state.totalRemainingClientSessions}',
        '',
      ],
      [
        'Summary',
        'Low-session clients',
        '',
        '',
        '${state.lowSessionClientsCount}',
        '',
      ],
      [
        'Commission',
        'Pending',
        '',
        'pending',
        _formatPeso(state.pendingCommissions),
        '',
      ],
      [
        'Commission',
        'Approved',
        '',
        'approved',
        _formatPeso(state.approvedCommissions),
        '',
      ],
      [
        'Commission',
        'Paid',
        '',
        'paid',
        _formatPeso(state.paidCommissions),
        '',
      ],
    ];

    for (final coach in state.coaches) {
      final coachClients = state.clients
          .where((client) => client.isActive && client.coachId == coach.id)
          .length;
      final coachSessions = state.sessions
          .where((session) =>
              session.coachId == coach.id &&
              session.status == SessionStatus.completed)
          .length;
      final coachEarnings = state.commissions
          .where((commission) => commission.coachId == coach.id)
          .fold<double>(
            0,
            (total, commission) => total + commission.commissionAmount,
          );
      final safeName = _spreadsheetSafeName(coach.name);

      rows
        ..add([
          'Coach',
          'Active clients',
          safeName,
          '',
          '$coachClients',
          '',
        ])
        ..add([
          'Coach',
          'Completed sessions',
          safeName,
          '',
          '$coachSessions',
          '',
        ])
        ..add([
          'Coach',
          'Recorded commissions',
          safeName,
          '',
          _formatPeso(coachEarnings),
          '',
        ]);
    }

    return '${rows.map(_encodeRow).join('\r\n')}\r\n';
  }

  static String _spreadsheetSafeName(String name) {
    if (RegExp(r'^[\s\uFEFF]*[=+\-@]').hasMatch(name)) return "'$name";
    return name;
  }

  static String _formatPeso(double amount) {
    if (!amount.isFinite) {
      throw StateError('The report contains a non-finite peso amount.');
    }
    final fixed = amount.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final integer = parts.first;
    final grouped = StringBuffer();
    for (var index = 0; index < integer.length; index++) {
      if (index > 0 && (integer.length - index) % 3 == 0) {
        grouped.write(',');
      }
      grouped.write(integer[index]);
    }
    return '₱${amount < 0 ? '-' : ''}$grouped.${parts.last}';
  }

  static String _encodeRow(List<String> cells) =>
      cells.map((cell) => '"${cell.replaceAll('"', '""')}"').join(',');
}

class GymPerformanceCsvExporter {
  GymPerformanceCsvExporter({Directory? outputDirectory})
      : _outputDirectory = outputDirectory;

  final Directory? _outputDirectory;

  Future<File> export(AtlasState state, {DateTime? generatedAt}) async {
    final exportedAt = generatedAt ?? DateTime.now();
    final documentsDirectory =
        _outputDirectory ?? await getApplicationDocumentsDirectory();
    final exportDirectory = Directory(
      '${documentsDirectory.path}${Platform.pathSeparator}exports',
    );
    await exportDirectory.create(recursive: true);

    final timestamp =
        exportedAt.toIso8601String().replaceAll(RegExp(r'[^0-9]'), '');
    final file = File(
      '${exportDirectory.path}${Platform.pathSeparator}atlas_gym_performance_$timestamp.csv',
    );
    await file.writeAsString(
      GymPerformanceCsv.build(state, generatedAt: exportedAt),
      encoding: utf8,
      flush: true,
    );
    return file;
  }
}

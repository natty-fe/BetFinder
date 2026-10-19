import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../auth/application/auth_providers.dart';
import '../data/notification_api.dart';

const contractReminderOffsets = ['3m', '2m', '1m', '15d', '7d'];
const billReminderOffsets = [
  '3d',
  '1d',
  'due',
  'overdue_1',
  'overdue_2',
  'overdue_3',
  'overdue_4',
  'overdue_5',
];

final notificationApiProvider = Provider<NotificationApi>((ref) {
  ref.watch(authControllerProvider);
  final client = ref.watch(supabaseClientProvider);
  if (client.auth.currentSession?.accessToken.isNotEmpty != true) {
    throw StateError('Sign in to view and manage notifications.');
  }
  final api = NotificationApi(
    baseUrl: Env.backendUrl,
    accessToken: () => client.auth.currentSession?.accessToken ?? '',
  );
  ref.onDispose(api.close);
  return api;
});

final notificationDashboardProvider =
    FutureProvider<NotificationDashboard>((ref) async {
  final api = ref.watch(notificationApiProvider);
  final responses = await Future.wait([
    api.getRows('/api/contracts'),
    api.getRows('/api/contracts/bills'),
    api.getRows('/api/contracts/reminders'),
    api.getRows('/api/contracts/notifications'),
    api.getRows('/api/contracts/preferences'),
  ]);
  return NotificationDashboard(
    contracts: responses[0].map(NotificationContract.fromJson).toList(),
    bills: responses[1].map(NotificationBill.fromJson).toList(),
    reminders: responses[2].map(ScheduledReminder.fromJson).toList(),
    notifications: responses[3].map(AppNotification.fromJson).toList(),
    preferences: ReminderPreferences.fromRows(responses[4]),
  );
});

class NotificationDashboard {
  const NotificationDashboard({
    required this.contracts,
    required this.bills,
    required this.reminders,
    required this.notifications,
    required this.preferences,
  });

  final List<NotificationContract> contracts;
  final List<NotificationBill> bills;
  final List<ScheduledReminder> reminders;
  final List<AppNotification> notifications;
  final ReminderPreferences preferences;

  NotificationContract? get upcomingContract {
    final active = contracts.where((contract) => contract.status == 'active');
    final sorted = active.toList()
      ..sort((a, b) => a.endDate.compareTo(b.endDate));
    return sorted.isEmpty ? null : sorted.first;
  }

  NotificationBill? get upcomingBill {
    final due = bills.where((bill) => bill.status != 'paid').toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return due.isEmpty ? null : due.first;
  }

  List<AppNotification> get unreadNotifications => notifications
      .where((notification) => notification.readAt == null)
      .toList();
}

class ReminderPreferences {
  const ReminderPreferences({
    this.enabledContractOffsets = contractReminderOffsets,
    this.enabledBillOffsets = billReminderOffsets,
    this.customBillDaysBefore,
    this.customContractDaysBefore,
    this.contractFinalEnabled = true,
    this.preferredTime = '09:00',
    this.channels = const {
      'in_app': true,
      'email': true,
      'telegram': true,
      'push': true,
    },
    this.language = 'en',
  });

  final List<String> enabledContractOffsets;
  final List<String> enabledBillOffsets;
  final int? customBillDaysBefore;
  final int? customContractDaysBefore;
  final bool contractFinalEnabled;
  final String preferredTime;
  final Map<String, bool> channels;
  final String language;

  factory ReminderPreferences.fromRows(List<Map<String, dynamic>> rows) {
    final globalPreferences =
        rows.where((item) => item['contract_id'] == null).toList();
    final row = globalPreferences.isNotEmpty
        ? globalPreferences.first
        : (rows.isEmpty ? null : rows.last);
    if (row == null) return const ReminderPreferences();
    return ReminderPreferences(
      enabledContractOffsets: _stringList(
        row['enabled_offsets'],
        fallback: contractReminderOffsets,
      ),
      enabledBillOffsets: _stringList(
        row['enabled_bill_offsets'],
        fallback: billReminderOffsets,
      ),
      customBillDaysBefore: _nullableInt(row['custom_bill_days_before']),
      customContractDaysBefore:
          _nullableInt(row['custom_contract_days_before']),
      contractFinalEnabled: row['contract_final_enabled'] as bool? ?? true,
      preferredTime: _timeText(row['preferred_time']),
      channels: _boolMap(row['channels']),
      language: row['language'] as String? ?? 'en',
    );
  }

  Map<String, dynamic> toJson() => {
        'enabledOffsets': enabledContractOffsets,
        'enabledBillOffsets': enabledBillOffsets,
        'customBillDaysBefore': customBillDaysBefore,
        'customContractDaysBefore': customContractDaysBefore,
        'contractFinalEnabled': contractFinalEnabled,
        'preferredTime': preferredTime,
        'channels': channels,
        'language': language,
      };

  static List<String> _stringList(
    Object? value, {
    required List<String> fallback,
  }) =>
      value is List
          ? value.whereType<String>().toList(growable: false)
          : fallback;

  static int? _nullableInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  static String _timeText(Object? value) {
    if (value is String && value.length >= 5) return value.substring(0, 5);
    return '09:00';
  }

  static Map<String, bool> _boolMap(Object? value) {
    const defaults = {
      'in_app': true,
      'email': true,
      'telegram': true,
      'push': true,
    };
    if (value is! Map) return defaults;
    return {
      for (final entry in defaults.entries)
        entry.key: value[entry.key] as bool? ?? entry.value,
    };
  }
}

class NotificationContract {
  const NotificationContract({
    required this.id,
    required this.endDate,
    required this.rentAmount,
    required this.status,
    required this.propertyTitle,
  });

  final String id;
  final DateTime endDate;
  final int rentAmount;
  final String status;
  final String propertyTitle;

  factory NotificationContract.fromJson(Map<String, dynamic> json) {
    final properties = json['properties'];
    return NotificationContract(
      id: _string(json, 'id'),
      endDate: _date(json['end_date'], 'end_date'),
      rentAmount: _int(json['rent_amount'], 'rent_amount'),
      status: _string(json, 'status'),
      propertyTitle: properties is Map
          ? properties['title'] as String? ?? 'Rental contract'
          : 'Rental contract',
    );
  }
}

class NotificationBill {
  const NotificationBill({
    required this.id,
    required this.dueDate,
    required this.amount,
    required this.status,
    required this.propertyTitle,
  });

  final String id;
  final DateTime dueDate;
  final int amount;
  final String status;
  final String propertyTitle;

  factory NotificationBill.fromJson(Map<String, dynamic> json) {
    final contract = json['contracts'];
    final properties = contract is Map ? contract['properties'] : null;
    return NotificationBill(
      id: _string(json, 'id'),
      dueDate: _date(json['due_date'], 'due_date'),
      amount: _int(json['amount'], 'amount'),
      status: _string(json, 'status'),
      propertyTitle: properties is Map
          ? properties['title'] as String? ?? 'Rent payment'
          : 'Rent payment',
    );
  }
}

class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.kind,
    required this.offsetLabel,
    required this.scheduledFor,
    required this.status,
  });

  final String id;
  final String kind;
  final String offsetLabel;
  final DateTime scheduledFor;
  final String status;

  factory ScheduledReminder.fromJson(Map<String, dynamic> json) =>
      ScheduledReminder(
        id: _string(json, 'id'),
        kind: _string(json, 'kind'),
        offsetLabel: _string(json, 'offset_label'),
        scheduledFor: _date(json['scheduled_for'], 'scheduled_for'),
        status: _string(json, 'status'),
      );
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.readAt,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: _string(json, 'id'),
        title: _string(json, 'title'),
        body: _string(json, 'body'),
        createdAt: _date(json['created_at'], 'created_at'),
        readAt:
            json['read_at'] == null ? null : _date(json['read_at'], 'read_at'),
      );
}

String _string(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value is String) return value;
  throw FormatException('Expected "$field" to be a string.');
}

DateTime _date(Object? value, String field) {
  final parsed = DateTime.tryParse(value?.toString() ?? '');
  if (parsed != null) return parsed;
  throw FormatException('Expected "$field" to be a valid date.');
}

int _int(Object? value, String field) {
  if (value is int) return value;
  final parsed = int.tryParse(value?.toString() ?? '');
  if (parsed != null) return parsed;
  throw FormatException('Expected "$field" to be an integer.');
}

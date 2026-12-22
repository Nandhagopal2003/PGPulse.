import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final localDataStoreProvider = Provider<LocalDataStore>(
  (ref) => LocalDataStore(),
);

abstract final class LocalDataKeys {
  static const beds = 'pgpulse.data.v1.beds';
  static const rooms = 'pgpulse.data.v1.rooms';
  static const ownerPgs = 'pgpulse.data.v1.owner_pgs';
  static const selectedOwnerPg = 'pgpulse.data.v1.selected_owner_pg';
  static const tenants = 'pgpulse.data.v1.tenants';
  static const listings = 'pgpulse.data.v1.listings';
  static const complaints = 'pgpulse.data.v1.complaints';
  static const tenantRequests = 'pgpulse.data.v1.tenant_requests';
  static const plan = 'pgpulse.data.v1.plan';
  static const staff = 'pgpulse.data.v1.staff';
  static const bookings = 'pgpulse.data.v1.bookings';
  static const savedPgs = 'pgpulse.data.v1.saved_pgs';
  static const rentLedger = 'pgpulse.data.v1.rent_ledger';
  static const payLaterRequests = 'pgpulse.data.v1.pay_later_requests';
  static const leaveRequests = 'pgpulse.data.v1.leave_requests';
  static const gateLogs = 'pgpulse.data.v1.gate_logs';
  static const visitorLogs = 'pgpulse.data.v1.visitor_logs';
  static const ebReadings = 'pgpulse.data.v1.eb_readings';
  static const roomTasks = 'pgpulse.data.v1.room_tasks';
  static const ownerApplications = 'pgpulse.data.v1.owner_applications';
  static const wardenInvitations = 'pgpulse.data.v1.warden_invitations';
  static const wardenAssignments = 'pgpulse.data.v1.warden_assignments';
  static const all = [
    beds,
    rooms,
    ownerPgs,
    selectedOwnerPg,
    tenants,
    listings,
    complaints,
    tenantRequests,
    plan,
    staff,
    bookings,
    savedPgs,
    rentLedger,
    payLaterRequests,
    leaveRequests,
    gateLogs,
    visitorLogs,
    ebReadings,
    roomTasks,
    ownerApplications,
    wardenInvitations,
    wardenAssignments,
  ];
}

class LocalDataStore {
  LocalDataStore([this._preferences]);

  final SharedPreferences? _preferences;
  Future<void> _pendingWrites = Future<void>.value();

  List<T> readList<T>({
    required String key,
    required T Function(Object?) decode,
    required List<T> defaults,
  }) {
    final raw = _preferences?.getString(key);
    if (raw == null) {
      return List<T>.of(defaults);
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const FormatException('Expected a JSON list.');
      }
      return decoded.map<T>(decode).toList();
    } on FormatException catch (error, stackTrace) {
      _reportReadError(key, error, stackTrace);
    } on TypeError catch (error, stackTrace) {
      _reportReadError(key, error, stackTrace);
    } on ArgumentError catch (error, stackTrace) {
      _reportReadError(key, error, stackTrace);
    }
    return List<T>.of(defaults);
  }

  T readObject<T>({
    required String key,
    required T Function(Object?) decode,
    required T defaults,
  }) {
    final raw = _preferences?.getString(key);
    if (raw == null) {
      return defaults;
    }

    try {
      return decode(jsonDecode(raw));
    } on FormatException catch (error, stackTrace) {
      _reportReadError(key, error, stackTrace);
    } on TypeError catch (error, stackTrace) {
      _reportReadError(key, error, stackTrace);
    } on ArgumentError catch (error, stackTrace) {
      _reportReadError(key, error, stackTrace);
    }
    return defaults;
  }

  Set<String> readStringSet({
    required String key,
    required Set<String> defaults,
  }) {
    final values = readList<String>(
      key: key,
      decode: (value) {
        if (value is! String) {
          throw const FormatException('Expected a string value.');
        }
        return value;
      },
      defaults: defaults.toList(),
    );
    return values.toSet();
  }

  void writeJson(String key, Object value) {
    final preferences = _preferences;
    if (preferences == null) {
      return;
    }

    final encoded = jsonEncode(value);
    _pendingWrites = _pendingWrites.then((_) async {
      try {
        final saved = await preferences.setString(key, encoded);
        if (!saved) {
          _reportWriteError(
            key,
            StateError('SharedPreferences rejected the write.'),
          );
        }
      } on Exception catch (error, stackTrace) {
        _reportWriteError(key, error, stackTrace);
      }
    });
  }

  Future<void> flush() => _pendingWrites;

  Future<void> clearAll() async {
    await flush();
    final preferences = _preferences;
    if (preferences == null) {
      return;
    }
    for (final key in LocalDataKeys.all) {
      if (!await preferences.remove(key)) {
        throw StateError('Could not clear local demo data for "$key".');
      }
    }
  }

  void _reportReadError(String key, Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'local demo data',
        context: ErrorDescription(
          'while reading "$key"; built-in sample data will be used',
        ),
      ),
    );
  }

  void _reportWriteError(String key, Object error, [StackTrace? stackTrace]) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'local demo data',
        context: ErrorDescription('while saving "$key"'),
      ),
    );
  }
}

abstract class PersistedListNotifier<T> extends Notifier<List<T>> {
  String get storageKey;
  List<T> get defaultValues;
  T decodeValue(Object? value);
  Map<String, Object?> encodeValue(T value);

  @override
  List<T> build() {
    final store = ref.watch(localDataStoreProvider);
    return store.readList(
      key: storageKey,
      decode: decodeValue,
      defaults: defaultValues,
    );
  }

  void persist() {
    ref
        .read(localDataStoreProvider)
        .writeJson(storageKey, state.map(encodeValue).toList());
  }
}

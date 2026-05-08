import 'package:flutter/material.dart';
import '../services/sms_service.dart';
import '../services/notification_service.dart';

class SmsProvider extends ChangeNotifier {
  final SmsService _smsService;
  final NotificationService _notificationService;

  SmsProvider(this._smsService, this._notificationService);

  bool _syncing = false;
  bool get syncing => _syncing;

  bool _hasPermission = false;
  bool get hasPermission => _hasPermission;

  String? _lastSyncError;
  String? get lastSyncError => _lastSyncError;

  int _lastSyncCount = 0;
  int get lastSyncCount => _lastSyncCount;

  Future<void> checkPermission() async {
    _hasPermission = await _smsService.hasPermission();
    notifyListeners();
  }

  Future<bool> requestPermission() async {
    _hasPermission = await _smsService.requestPermission();
    notifyListeners();
    return _hasPermission;
  }

  Future<int> sync({int? defaultAccountId}) async {
    if (_syncing) return 0;
    _syncing = true;
    _lastSyncError = null;
    notifyListeners();

    try {
      final count = await _smsService.syncInbox(
          defaultAccountId: defaultAccountId);
      _lastSyncCount = count;
      if (count > 0) {
        await _notificationService.showNewTransactionsNotification(count);
      }
      return count;
    } catch (e) {
      _lastSyncError = e.toString();
      return 0;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  Future<int> importHistorical({int? defaultAccountId}) async {
    if (_syncing) return 0;
    _syncing = true;
    _lastSyncError = null;
    notifyListeners();

    try {
      final count = await _smsService.importHistorical(
          defaultAccountId: defaultAccountId);
      _lastSyncCount = count;
      return count;
    } catch (e) {
      _lastSyncError = e.toString();
      return 0;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }
}

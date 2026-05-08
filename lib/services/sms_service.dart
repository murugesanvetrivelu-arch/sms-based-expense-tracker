import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/repositories/account_repository.dart';
import 'sms_parser_service.dart';

class SmsService {
  final SmsParserService _parser;
  final TransactionRepository _txRepo;
  final AccountRepository _accountRepo;
  final SmsQuery _query = SmsQuery();

  SmsService(this._parser, this._txRepo, this._accountRepo);

  /// Request SMS read permission.
  Future<bool> requestPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  Future<bool> hasPermission() async {
    return Permission.sms.isGranted;
  }

  /// Sync SMS inbox for bank transactions since last sync.
  /// Returns the count of newly added transactions.
  Future<int> syncInbox({int? defaultAccountId}) async {
    final hasPerms = await hasPermission();
    if (!hasPerms) return 0;

    final prefs = await SharedPreferences.getInstance();
    final lastSync = prefs.getInt(AppConstants.keyLastSmsSync) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;

    // Get accounts to find a default
    final accounts = await _accountRepo.getAll();
    final effectiveDefaultId = defaultAccountId ??
        (accounts.isNotEmpty ? accounts.first.id! : 1);

    // Read SMS from all bank senders
    List<SmsMessage> messages = [];
    try {
      // Try to read from specific senders first
      for (final sender in _bankSenderPatterns) {
        final msgs = await _query.querySms(
          kinds: [SmsQueryKind.inbox],
          address: sender,
        );
        messages.addAll(msgs);
      }

      // If no sender-specific messages, read all and filter
      if (messages.isEmpty) {
        final allMsgs = await _query.querySms(
          kinds: [SmsQueryKind.inbox],
        );
        messages = allMsgs
            .where((m) => _looksLikeBankSms(m.address ?? '', m.body ?? ''))
            .toList();
      }
    } catch (_) {
      return 0;
    }

    // Filter to new messages since last sync
    final newMessages = messages.where((m) {
      final ts = m.date?.millisecondsSinceEpoch ?? 0;
      return ts > lastSync;
    }).toList();

    int added = 0;
    for (final msg in newMessages) {
      final body = msg.body;
      if (body == null || body.isEmpty) continue;

      // Skip if already in DB (dedup by SMS body)
      final exists = await _txRepo.existsBySmsBody(body);
      if (exists) continue;

      final date = msg.date ?? DateTime.now();
      final parsed = _parser.parse(body, date);
      if (parsed == null) continue;

      // Check for a possible duplicate — same amount+type within 10 minutes
      final possibleDuplicate = await _txRepo.findPossibleDuplicate(
        parsed.amount,
        parsed.type,
        date,
      );
      final tx = (await _parser.toTransaction(parsed, body, effectiveDefaultId))
          .copyWith(isDuplicateSuspect: possibleDuplicate != null);

      final txId = await _txRepo.insert(tx);

      // Update account balance if we have balance info
      if (parsed.availableBalance != null && tx.accountId > 0) {
        await _accountRepo.updateBalance(
            tx.accountId, parsed.availableBalance!);
      } else {
        // Adjust balance manually
        final account = await _accountRepo.getById(tx.accountId);
        if (account != null) {
          final delta = tx.type.index == 0
              ? -tx.amount // expense
              : tx.amount; // income
          await _accountRepo.updateBalance(
              tx.accountId, account.balance + delta);
        }
      }

      if (txId > 0) added++;
    }

    // Update last sync time
    await prefs.setInt(AppConstants.keyLastSmsSync, now);
    return added;
  }

  /// Read all historical SMS and import transactions.
  /// This is meant for the first-time full import.
  Future<int> importHistorical({int? defaultAccountId, int daysBack = 90}) async {
    final hasPerms = await hasPermission();
    if (!hasPerms) return 0;

    final accounts = await _accountRepo.getAll();
    final effectiveDefaultId = defaultAccountId ??
        (accounts.isNotEmpty ? accounts.first.id! : 1);

    List<SmsMessage> messages = [];
    try {
      final allMsgs = await _query.querySms(
        kinds: [SmsQueryKind.inbox],
      );
      final cutoff = DateTime.now()
          .subtract(Duration(days: daysBack))
          .millisecondsSinceEpoch;
      messages = allMsgs.where((m) {
        final ts = m.date?.millisecondsSinceEpoch ?? 0;
        return ts >= cutoff &&
            _looksLikeBankSms(m.address ?? '', m.body ?? '');
      }).toList();
    } catch (_) {
      return 0;
    }

    int added = 0;
    for (final msg in messages) {
      final body = msg.body;
      if (body == null || body.isEmpty) continue;

      final exists = await _txRepo.existsBySmsBody(body);
      if (exists) continue;

      final date = msg.date ?? DateTime.now();
      final parsed = _parser.parse(body, date);
      if (parsed == null) continue;

      final possibleDuplicate = await _txRepo.findPossibleDuplicate(
        parsed.amount,
        parsed.type,
        date,
      );
      final tx = (await _parser.toTransaction(parsed, body, effectiveDefaultId))
          .copyWith(isDuplicateSuspect: possibleDuplicate != null);

      final txId = await _txRepo.insert(tx);
      if (txId > 0) added++;
    }

    // Mark sync time
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
        AppConstants.keyLastSmsSync, DateTime.now().millisecondsSinceEpoch);

    return added;
  }

  bool _looksLikeBankSms(String address, String body) {
    final addrUp = address.toUpperCase();
    // Check known bank sender IDs
    for (final id in _bankSenderPatterns) {
      if (addrUp.contains(id.toUpperCase())) return true;
    }
    // Fallback: body has bank keywords
    final lower = body.toLowerCase();
    return (lower.contains('debited') || lower.contains('credited')) &&
        (lower.contains('rs') || lower.contains('inr') || lower.contains('₹'));
  }

  static const List<String> _bankSenderPatterns = [
    'SBI', 'ICICI', 'HDFC', 'AXIS', 'KOTAK', 'PNB', 'BOI',
    'CANARA', 'CENTRAL', 'IDBI', 'RBL', 'INDUS', 'YES', 'SC',
    'CITI', 'HSBC', 'DBS', 'PAYTM', 'PHONEPE', 'GPAY', 'AMAZON',
    'UPI', 'BHIM',
  ];
}

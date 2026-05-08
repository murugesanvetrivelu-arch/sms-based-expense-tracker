import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'data/database/database_helper.dart';
import 'data/repositories/account_repository.dart';
import 'data/repositories/category_repository.dart';
import 'data/repositories/transaction_repository.dart';
import 'services/notification_service.dart';
import 'services/sms_parser_service.dart';
import 'services/sms_service.dart';
import 'providers/account_provider.dart';
import 'providers/category_provider.dart';
import 'providers/transaction_provider.dart';
import 'providers/sms_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF1A1928),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Init notification service
  await NotificationService().initialize();

  // Wire up dependencies
  final db = DatabaseHelper();
  final accountRepo = AccountRepository(db);
  final categoryRepo = CategoryRepository(db);
  final txRepo = TransactionRepository(db);
  final smsParser = SmsParserService(accountRepo, categoryRepo);
  final smsService = SmsService(smsParser, txRepo, accountRepo);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AccountProvider(accountRepo)),
        ChangeNotifierProvider(create: (_) => CategoryProvider(categoryRepo)),
        ChangeNotifierProvider(
            create: (_) => TransactionProvider(txRepo, accountRepo)),
        ChangeNotifierProvider(
            create: (_) => SmsProvider(smsService, NotificationService())),
      ],
      child: const App(),
    ),
  );
}

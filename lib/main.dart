import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'data/session.dart';
import 'providers/providers.dart';
import 'router.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  final restored = await restoreSession();
  runApp(ProviderScope(overrides: [currentUserProvider.overrideWith((ref) => restored)], child: const MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'SKM School',
      theme: appTheme,
      scaffoldMessengerKey: messengerKey,
      routerConfig: router,
    );
  }
}

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/auth/cubit/auth_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Increase the flutter/keyevent channel buffer to prevent "message discarded"
  // warnings on Flutter Web when keyboard events fire during engine startup.
  ui.channelBuffers.resize('flutter/keyevent', 100);

  await dotenv.load(fileName: '.env');

  final supabaseUrl = dotenv.env['SUPABASE_URL']?.trim() ?? '';
  final anonKey = dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';
  final serviceRoleKey = dotenv.env['SUPABASE_SERVICE_ROLE_KEY']?.trim();

  debugPrint('SUPABASE_URL loaded: ${supabaseUrl.isNotEmpty}');
  debugPrint('SUPABASE_ANON_KEY loaded: ${anonKey.isNotEmpty}');
  debugPrint('SUPABASE_SERVICE_ROLE_KEY loaded: ${serviceRoleKey?.isNotEmpty == true}');

  if (supabaseUrl.isEmpty) {
    throw Exception('SUPABASE_URL not configured. Add to .env file: SUPABASE_URL=your_url');
  }
  if (anonKey.isEmpty) {
    throw Exception('SUPABASE_ANON_KEY not configured. Add to .env file: SUPABASE_ANON_KEY=your_key');
  }

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: anonKey,
    debug: true,
  );

  if (serviceRoleKey != null && serviceRoleKey.isNotEmpty) {
    debugPrint('SUPABASE_SERVICE_ROLE_KEY is configured. Keep this value secret and do not ship it in public builds.');
  }

  runApp(const BoardingHouseApp());
}

class BoardingHouseApp extends StatelessWidget {
  const BoardingHouseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const _AppRoot();
  }
}

class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  late final AuthCubit _authCubit = AuthCubit()..restoreSession();
  final ThemeCubit _themeCubit = ThemeCubit();
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.router(_authCubit);
  }

  @override
  void dispose() {
    _authCubit.close();
    _themeCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authCubit),
        BlocProvider.value(value: _themeCubit),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp.router(
            title: 'Boarding House',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}

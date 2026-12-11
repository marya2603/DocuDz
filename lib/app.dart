import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data/auth_repository.dart';
import 'l10n/gen/app_localizations.dart';
import 'screens/home_shell.dart';
import 'state/app_cubit.dart';
import 'theme/app_theme.dart';

class DocuDzApp extends StatelessWidget {
  const DocuDzApp({
    super.key,
    this.cubit,
    this.home,
    this.navigatorKey,
    this.auth,
    this.messengerKey,
  });

  /// Optional cubit for tests; in production the cubit is provided by
  /// [BlocProvider] in main.dart.
  final AppCubit? cubit;

  /// Overridable start screen (onboarding on first launch, a given screen in
  /// screenshot tests).
  final Widget? home;
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Real Firebase repository in production. Tests leave it null and get a
  /// [FakeAuthRepository], so Firebase never starts in tests.
  final AuthRepository? auth;
  final GlobalKey<ScaffoldMessengerState>? messengerKey;

  @override
  Widget build(BuildContext context) {
    final effectiveCubit = cubit ?? context.read<AppCubit>();
    return RepositoryProvider<AuthRepository>.value(
      value: auth ?? FakeAuthRepository(),
      child: BlocProvider.value(
        value: effectiveCubit,
        child: Builder(
          builder: (context) {
            final locale = context.watch<AppCubit>().locale;
            return MaterialApp(
              navigatorKey: navigatorKey,
              debugShowCheckedModeBanner: false,
              onGenerateTitle: (c) => AppLocalizations.of(c).appName,
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: AppTheme.light(locale),
              darkTheme: AppTheme.dark(locale),
              // v1 ships the light theme; the dark scheme is defined and ready.
              themeMode: ThemeMode.light,
              // Language switch is instant: no theme cross-fade on low-end phones.
              themeAnimationDuration: Duration.zero,
              home: home ?? const HomeShell(),
              scaffoldMessengerKey: messengerKey,
            );
          },
        ),
      ),
    );
  }
}
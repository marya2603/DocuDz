import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'data/auth_repository.dart';
import 'data/progress_store.dart';
import 'data/services_repository.dart';
import 'screens/onboarding_screen.dart';
import 'state/app_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Date symbols for ar_DZ / fr / en are compiled in: no network needed.
  await initializeDateFormatting();
  await Firebase.initializeApp();
   final catalog = await const ServicesRepository().load(rootBundle);
  final auth = FirebaseAuthRepository();
  final store = await SqliteProgressStore.open();
  store.switchUser(auth.currentUser?.uid); // restored session -> its progress
  final firstLaunch = store.loadLanguage() == null;
  final cubit = AppCubit(catalog: catalog, store: store);
  auth.changes.listen((user) => cubit.setUser(user?.uid));
  runApp(BlocProvider.value(
    value: cubit,
    child: DocuDzApp(
      auth: auth,
      home: firstLaunch ? const OnboardingScreen() : null,
    ),
  ));
}
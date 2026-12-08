import 'package:docudz/models/models.dart';
import 'package:docudz/state/app_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_harness.dart';

void main() {
  late Catalog catalog;
  late AppCubit cubit;

  setUpAll(() => catalog = loadCatalog());
  setUp(() => cubit = demoCubit(catalog, 'en'));
  tearDown(() => cubit.close());

  test('initial state comes from the store', () {
    expect(cubit.state.locale, const Locale('en'));
    expect(cubit.state.lastServiceId, 'passport');
    expect(cubit.state.isTicked('passport', 'p_form'), isTrue);
  });

  test('toggle emits a new state', () async {
    final emitted = expectLater(
      cubit.stream,
      emits(predicate<AppState>((s) => s.isTicked('passport', 'p_residence'))),
    );
    cubit.toggle('passport', 'p_residence');
    await emitted;
  });

  test('openService updates the Continue card and selectors', () {
    cubit.openService('cnas');
    expect(cubit.state.lastServiceId, 'cnas');
    expect(cubit.state.costsServiceId, 'cnas');
    expect(cubit.state.officesServiceId, 'cnas');
  });

  test('setLocale emits once, and not at all for the same locale', () async {
    final states = <AppState>[];
    final sub = cubit.stream.listen(states.add);
    cubit.setLocale(const Locale('en')); // same locale: ignored
    cubit.setLocale(const Locale('ar'));
    await Future<void>.delayed(Duration.zero);
    expect(states.length, 1);
    expect(states.single.locale, const Locale('ar'));
    await sub.cancel();
  });

  test('setQty is clamped to 0..99', () {
    final photos = catalog.service('passport').fees.firstWhere((f) => f.id == 'pf_photos');
    cubit.setQty(photos, 500);
    expect(cubit.qtyOf(photos), 99);
    cubit.setQty(photos, -3);
    expect(cubit.qtyOf(photos), 0);
  });

  test('un-ticking restores the next missing document', () {
    final passport = catalog.service('passport');
    cubit.setTicked('passport', 'p_form', false);
    expect(cubit.nextMissing(passport)!.id, 'p_form');
  });
}
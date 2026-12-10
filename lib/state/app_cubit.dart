// State management with flutter_bloc (Cubit).
//
// AppState is now an immutable snapshot of UI state. AppCubit holds the
// mutable dependencies (ProgressStore, clock) and emits new AppState
// snapshots on every change. Widgets read state via context.watch<AppCubit>()
// (rebuilds on change) or context.read<AppCubit>() (no rebuild, event-only).
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/progress_store.dart';
import '../models/models.dart';

/// Immutable snapshot of all UI state. Equality is based on all fields so
/// Bloc can skip rebuilds when nothing changed.
class AppState extends Equatable {
  const AppState({
    required this.catalog,
    required this.locale,
    this.ticks = const {},
    this.lastServiceId,
    this.feeQty = const {},
    this.feeEnabled = const {},
    this.costsServiceId = 'passport',
    this.officesServiceId = 'passport',
    this.wilayaCode = '16',
  });

  final Catalog catalog;
  final Locale locale;
  final Map<String, Set<String>> ticks;
  final String? lastServiceId;
  final Map<String, int> feeQty;
  final Map<String, bool> feeEnabled;
  final String costsServiceId;
  final String officesServiceId;
  final String wilayaCode;

  // ---- Checklist -----------------------------------------------------------

  bool isTicked(String serviceId, String docId) =>
      ticks[serviceId]?.contains(docId) ?? false;

  int doneCount(Service s) =>
      s.documents.where((d) => isTicked(s.id, d.id)).length;

  double progress(Service s) =>
      s.documents.isEmpty ? 0 : doneCount(s) / s.documents.length;

  DocumentItem? nextMissing(Service s) {
    for (final d in s.documents) {
      if (!isTicked(s.id, d.id)) return d;
    }
    return null;
  }

  // ---- Calculator ----------------------------------------------------------

  int qtyOf(FeeItem f) => feeQty[f.id] ?? f.qty;

  bool enabledOf(FeeItem f) =>
      !f.optional || (feeEnabled[f.id] ?? f.enabledByDefault);

  int lineTotal(FeeItem f) => enabledOf(f) ? f.amount * qtyOf(f) : 0;

  int subtotal(Service s, {required bool official}) => s.fees
      .where((f) => f.isOfficial == official)
      .fold(0, (sum, f) => sum + lineTotal(f));

  int total(Service s) => s.fees.fold(0, (sum, f) => sum + lineTotal(f));

  AppState copyWith({
    Catalog? catalog,
    Locale? locale,
    Map<String, Set<String>>? ticks,
    String? lastServiceId,
    Map<String, int>? feeQty,
    Map<String, bool>? feeEnabled,
    String? costsServiceId,
    String? officesServiceId,
    String? wilayaCode,
  }) {
    return AppState(
      catalog: catalog ?? this.catalog,
      locale: locale ?? this.locale,
      ticks: ticks ?? this.ticks,
      lastServiceId: lastServiceId ?? this.lastServiceId,
      feeQty: feeQty ?? this.feeQty,
      feeEnabled: feeEnabled ?? this.feeEnabled,
      costsServiceId: costsServiceId ?? this.costsServiceId,
      officesServiceId: officesServiceId ?? this.officesServiceId,
      wilayaCode: wilayaCode ?? this.wilayaCode,
    );
  }

  @override
  List<Object?> get props => [
        catalog,
        locale,
        ticks,
        lastServiceId,
        feeQty,
        feeEnabled,
        costsServiceId,
        officesServiceId,
        wilayaCode,
      ];
}

/// Cubit that owns the mutable store and clock, and emits [AppState]
/// snapshots. One instance lives for the lifetime of the app.
class AppCubit extends Cubit<AppState> {
  AppCubit({
    required this.catalog,
    required ProgressStore store,
    Locale? locale,
    DateTime Function()? clock,
    String? lastServiceId,
  })  : _store = store,
        _clock = clock ?? DateTime.now,
        super(AppState(
          catalog: catalog,
          locale: locale ?? Locale(store.loadLanguage() ?? 'fr'),
          ticks: store.loadTicks(),
          lastServiceId: lastServiceId,
        ));

  final Catalog catalog;
  final ProgressStore _store;
  final DateTime Function() _clock;

  Locale get locale => state.locale;

  /// Service the user opened most recently ("Continue where you left off").
  String? get lastServiceId => state.lastServiceId;

  String get costsServiceId => state.costsServiceId;
  String get officesServiceId => state.officesServiceId;
  String get wilayaCode => state.wilayaCode;

  DateTime now() => _clock();

  // ---- Locale --------------------------------------------------------------

  void setLocale(Locale locale) {
    if (locale == state.locale) return;
    _store.saveLanguage(locale.languageCode);
    emit(state.copyWith(locale: locale));
  }
  void persistLocale() => _store.saveLanguage(state.locale.languageCode);
    /// Switch to another account's progress (null = guest) and reload it.
  void setUser(String? uid) {
    if ((uid ?? 'guest') == _store.userKey) return;
    _store.switchUser(uid);
    emit(AppState(
      catalog: catalog,
      locale: state.locale,
      ticks: _store.loadTicks(),
      wilayaCode: state.wilayaCode,
    ));
  }

  // ---- Checklist (delegated to state) --------------------------------------

  bool isTicked(String serviceId, String docId) =>
      state.isTicked(serviceId, docId);

  int doneCount(Service s) => state.doneCount(s);

  double progress(Service s) => state.progress(s);

  DocumentItem? nextMissing(Service s) => state.nextMissing(s);

  void toggle(String serviceId, String docId) =>
      setTicked(serviceId, docId, !state.isTicked(serviceId, docId));

  void setTicked(String serviceId, String docId, bool value) {
    final next = Map<String, Set<String>>.from(state.ticks);
    final set = Set<String>.from(next[serviceId] ?? {});
    value ? set.add(docId) : set.remove(docId);
    next[serviceId] = set;
    _store.saveTick(serviceId, docId, value);
    emit(state.copyWith(ticks: next, lastServiceId: serviceId));
  }

  // ---- Calculator (delegated to state) -------------------------------------

  int qtyOf(FeeItem f) => state.qtyOf(f);

  bool enabledOf(FeeItem f) => state.enabledOf(f);

  int lineTotal(FeeItem f) => state.lineTotal(f);

  int subtotal(Service s, {required bool official}) =>
      state.subtotal(s, official: official);

  int total(Service s) => state.total(s);

  void setQty(FeeItem f, int qty) {
    final next = Map<String, int>.from(state.feeQty)..[f.id] = qty.clamp(0, 99);
    emit(state.copyWith(feeQty: next));
  }

  void setEnabled(FeeItem f, bool enabled) {
    final next = Map<String, bool>.from(state.feeEnabled)..[f.id] = enabled;
    emit(state.copyWith(feeEnabled: next));
  }

  // ---- Navigation / tab state ----------------------------------------------

  void openService(String serviceId) {
    emit(state.copyWith(
      lastServiceId: serviceId,
      costsServiceId: serviceId,
      officesServiceId: serviceId,
    ));
  }

  void selectCostsService(String id) =>
      emit(state.copyWith(costsServiceId: id));

  void selectOfficesService(String id) =>
      emit(state.copyWith(officesServiceId: id));

  void selectWilaya(String code) => emit(state.copyWith(wilayaCode: code));
}
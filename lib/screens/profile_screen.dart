import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/auth_repository.dart';
import '../l10n/gen/app_localizations.dart';
import '../state/app_cubit.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthRepository>();
    return StreamBuilder<AppUser?>(
      stream: auth.changes,
      initialData: auth.currentUser,
      builder: (context, snap) {
        final user = snap.data;
        return Scaffold(
          appBar: AppBar(title: Text(AppLocalizations.of(context).navProfile)),
          body: user == null ? const _SignedOut() : _Profile(user: user),
        );
      },
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.person_outline, size: 64),
            const SizedBox(height: 12),
            Text(l.profileSignInPrompt, textAlign: TextAlign.center),
            const SizedBox(height: 16),
                        FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
              ),
              child: Text(l.profileLogin),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SignupScreen()),
              ),
              child: Text(l.authSignupAction),
            ),
          ],
        ),
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = context.watch<AppCubit>().state;
    final ml = MaterialLocalizations.of(context);

    // Only services the user has started (at least 1 document ticked).
    final started = state.catalog.services
        .where((s) => state.doneCount(s) > 0)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(user.name.isEmpty ? user.email : user.name),
          subtitle: Text(user.email),
        ),
        if (user.createdAt != null)
          ListTile(
            leading: const Icon(Icons.calendar_today_outlined),
            title: Text(
                l.profileMemberSince(ml.formatMediumDate(user.createdAt!))),
          ),
        const Divider(),
        Text(l.profileHistory, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (started.isEmpty) Text(l.profileHistoryEmpty),
        for (final s in started)
          ListTile(
            leading: Icon(
              state.doneCount(s) == s.documents.length
                  ? Icons.check_circle
                  : Icons.timelapse,
            ),
            title: Text(s.shortTitle.of(state.locale)),
            subtitle: Text(
              state.doneCount(s) == s.documents.length
                  ? l.profileCompleted
                  : l.profileInProgress(
                      state.doneCount(s), s.documents.length),
            ),
          ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          icon: const Icon(Icons.logout),
          label: Text(l.profileLogout),
          onPressed: () => _confirmLogout(context),
        ),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final auth = context.read<AuthRepository>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.profileLogoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.profileCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.profileLogout),
          ),
        ],
      ),
    );
    if (ok == true) await auth.logout();
  }
}
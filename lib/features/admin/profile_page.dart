import 'package:flutter/material.dart';

import '../../components/layout/fleet_page.dart';
import '../../components/shared/paged_list.dart';
import '../../core/models/api_model.dart';
import '../../core/network/fleet_scope.dart';
import '../auth/data/auth_repository.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Future<Json>? _profile;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _profile ??= AuthRepository(FleetScope.of(context)).profile();
  }

  @override
  Widget build(BuildContext context) {
    final api = FleetScope.of(context);
    return FleetPage(
      title: 'Profile',
      actions: [
        OutlinedButton(
          onPressed: api.session.close,
          child: const Text('Sign out'),
        ),
      ],
      child: FutureBuilder<Json>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError) {
            return LoadFailure(
              snapshot.error!,
              () => setState(() => _profile = AuthRepository(api).profile()),
            );
          }
          return Text(snapshot.requireData.text('userEmail'));
        },
      ),
    );
  }
}

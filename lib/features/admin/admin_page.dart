import 'package:flutter/material.dart';

import '../../components/layout/placeholder_page.dart';
import '../../core/router/app_destination.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const PlaceholderPage(AppDestination.admin);
}

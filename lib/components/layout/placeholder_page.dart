import 'package:flutter/material.dart';

import '../../core/router/app_destination.dart';

class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage(this.destination, {super.key});

  final AppDestination destination;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: SafeArea(
        bottom: true,
        minimum: const EdgeInsets.symmetric(horizontal: 24),
        child: Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 20),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: SizedBox(
                width: double.infinity,
                child: Semantics(
                  header: true,
                  child: Text(
                    'This is the ${destination.label} page',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

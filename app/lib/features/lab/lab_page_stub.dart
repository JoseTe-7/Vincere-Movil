import 'package:flutter/material.dart';
import 'package:vincere_handball/app/navigation_leading.dart';

import '../../l10n/app_localizations.dart';

class LabPage extends StatelessWidget {
  const LabPage({super.key});

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(
        leading: const VincereNavigationLeading(),
        leadingWidth: 104,), body: Center(child: Text(AppLocalizations.of(context).labUnavailable)));
}

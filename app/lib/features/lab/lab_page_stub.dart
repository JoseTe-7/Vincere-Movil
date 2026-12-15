import 'package:flutter/material.dart';
import '../../app/vincere_app_bar.dart';

import '../../l10n/app_localizations.dart';

class LabPage extends StatelessWidget {
  const LabPage({super.key});

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: const VincereAppBar(), body: Center(child: Text(AppLocalizations.of(context).labUnavailable)));
}

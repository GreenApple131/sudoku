import 'package:material_ui/material_ui.dart';
import 'package:sudoku/l10n/app_localizations.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).statistics)),
      body: const SizedBox.expand(),
    );
  }
}

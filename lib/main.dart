import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'services/tournament_service.dart';
import 'services/theme_service.dart';
import 'services/auth_service.dart';
import 'services/prediction_service.dart';
import 'services/api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final authService = AuthService();
  await authService.init();

  final predictionService = PredictionService();
  if (authService.username != null) {
    await predictionService.loadMyPredictions(authService.username!);
  }

  final tournamentService = TournamentService();
  await tournamentService.seedDefaultTournament();
  final apiService = ApiService(tournamentService);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeService()),
        ChangeNotifierProvider.value(value: tournamentService),
        ChangeNotifierProvider.value(value: authService),
        ChangeNotifierProvider.value(value: predictionService),
        ChangeNotifierProvider.value(value: apiService),
      ],
      child: const WorldCupApp(),
    ),
  );
}

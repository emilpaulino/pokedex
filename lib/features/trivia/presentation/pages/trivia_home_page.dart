import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../app/widgets/connection_indicator.dart';
import '../../../../core/l10n/app_language_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/achievement.dart';
import '../../domain/usecases/trivia_rules.dart';
import '../providers/trivia_providers.dart';
import 'achievement_texts.dart';
import 'trivia_game_page.dart';

/// Inicio de la trivia: reglas, botón de jugar, ranking y logros.
class TriviaHomePage extends ConsumerWidget {
  const TriviaHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ranking = ref.watch(triviaRankingProvider);
    final unlocked =
        ref.watch(unlockedAchievementsProvider).value ?? const <Achievement>{};
    final sectionStyle = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.bold);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.triviaTitle,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          // Cambia el idioma de la trivia y de los datos de PokeAPI.
          PopupMenuButton<String>(
            tooltip: l10n.triviaLanguage,
            icon: const Icon(Icons.translate),
            onSelected: (code) =>
                ref.read(appLocaleProvider.notifier).set(Locale(code)),
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'es', child: Text('Español')),
              PopupMenuItem(value: 'en', child: Text('English')),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: ConnectionIndicator(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            l10n.triviaQuestion,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.triviaRules(
              TriviaRules.questionsPerGame,
              TriviaRules.optionsPerQuestion,
              TriviaRules.secondsPerQuestion,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TriviaGamePage()),
            ),
            icon: const Icon(Icons.play_arrow),
            label: Text(l10n.triviaPlay),
          ),
          const SizedBox(height: 28),
          Text(l10n.triviaRanking, style: sectionStyle),
          const SizedBox(height: 8),
          ranking.when(
            data: (records) {
              if (records.isEmpty) {
                return Text(
                  l10n.triviaNoGames,
                  style: const TextStyle(color: secondaryTextColor),
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < records.length; i++)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(child: Text('${i + 1}')),
                      title: Text(l10n.triviaScore(records[i].score)),
                      subtitle: Text(
                        '${l10n.triviaResultSummary(records[i].correctAnswers, records[i].totalQuestions)}'
                        ' · ${_formatDate(records[i].playedAt)}',
                      ),
                    ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => Text(l10n.triviaError),
          ),
          const SizedBox(height: 28),
          Text(l10n.triviaAchievements, style: sectionStyle),
          const SizedBox(height: 8),
          for (final achievement in Achievement.values)
            _AchievementTile(
              achievement: achievement,
              unlocked: unlocked.contains(achievement),
            ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}';
}

/// Un logro: con color y trofeo si está desbloqueado, en gris con candado si
/// no. El estado también va en texto para el lector de pantalla.
class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.achievement, required this.unlocked});

  final Achievement achievement;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, description) = achievementTexts(l10n, achievement);
    final color = unlocked ? achievementColor : secondaryTextColor;

    return Semantics(
      label: '$title. $description. ${unlocked ? '✓' : '🔒'}',
      excludeSemantics: true,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(
            unlocked ? Icons.emoji_events : Icons.lock_outline,
            color: color,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: unlocked ? null : secondaryTextColor,
          ),
        ),
        subtitle: Text(description),
      ),
    );
  }
}

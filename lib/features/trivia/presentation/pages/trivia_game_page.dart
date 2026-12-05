import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../app/widgets/connection_indicator.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../pokemon/presentation/widgets/pokemon_image.dart';
import '../../domain/usecases/trivia_rules.dart';
import '../providers/trivia_game_controller.dart';
import 'achievement_texts.dart';

/// Una partida de «¿Quién es este Pokémon?» (RF-TRV-01 y 02).
class TriviaGamePage extends ConsumerWidget {
  const TriviaGamePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final game = ref.watch(triviaGameControllerProvider);
    final controller = ref.read(triviaGameControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.triviaTitle),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: ConnectionIndicator(),
          ),
        ],
      ),
      body: SafeArea(
        child: switch (game.status) {
          TriviaStatus.loading => _Message(
            icon: null,
            text: l10n.triviaLoading,
          ),
          TriviaStatus.notEnoughData => _Message(
            icon: Icons.image_not_supported_outlined,
            text: l10n.triviaNotEnoughData(
              TriviaRules.minPokemonOffline,
              game.availablePokemon,
            ),
            actionLabel: l10n.triviaBack,
            onAction: () => Navigator.pop(context),
          ),
          TriviaStatus.error => _Message(
            icon: Icons.error_outline,
            text: l10n.triviaError,
            actionLabel: l10n.triviaRetry,
            onAction: controller.start,
          ),
          TriviaStatus.playing => _Question(game: game, controller: controller),
          TriviaStatus.finished => _Result(game: game, controller: controller),
        },
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({required this.game, required this.controller});

  final TriviaGameState game;
  final TriviaGameController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final question = game.question;
    final answer = question.pokemon.displayName;
    final textTheme = Theme.of(context).textTheme;

    final feedback = !game.answered
        ? null
        : game.timedOut
        ? l10n.triviaTimeUp(answer)
        : game.selected == answer
        ? l10n.triviaCorrect(answer)
        : l10n.triviaWrong(answer);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.triviaQuestionCount(game.index + 1, game.questions.length),
                style: textTheme.titleMedium,
              ),
            ),
            Text(
              l10n.triviaScore(game.score),
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Tiempo restante: barra y número (no solo la barra).
        Row(
          children: [
            Expanded(
              child: LinearProgressIndicator(
                value: game.secondsLeft / TriviaRules.secondsPerQuestion,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(40),
              child: Text(
                l10n.triviaSecondsLeft(game.secondsLeft),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          l10n.triviaQuestion,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        // La silueta: la imagen pintada de negro. Al responder se revela.
        Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: game.answered
                ? PokemonImage(
                    key: const ValueKey('revealed'),
                    url: question.pokemon.artworkUrl,
                    size: 220,
                  )
                : ColorFiltered(
                    key: ValueKey('silhouette-${game.index}'),
                    colorFilter: const ColorFilter.mode(
                      Colors.black,
                      BlendMode.srcIn,
                    ),
                    child: PokemonImage(
                      url: question.pokemon.artworkUrl,
                      size: 220,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        if (feedback != null) ...[
          Text(
            feedback,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
        ],
        for (final option in question.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Option(
              option: option,
              game: game,
              onTap: () => controller.answer(option),
            ),
          ),
        if (game.answered) ...[
          const SizedBox(height: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: controller.next,
            child: Text(
              game.isLastQuestion ? l10n.triviaSeeResult : l10n.triviaNext,
            ),
          ),
        ],
      ],
    );
  }
}

/// Una opción. Antes de responder es un botón; después muestra si era la
/// correcta o la elegida por error, con ícono y color (no solo color).
class _Option extends StatelessWidget {
  const _Option({
    required this.option,
    required this.game,
    required this.onTap,
  });

  final String option;
  final TriviaGameState game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (!game.answered) {
      return OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: onTap,
        child: Text(option),
      );
    }

    final isAnswer = option == game.question.pokemon.displayName;
    final isWrongChoice = option == game.selected && !isAnswer;
    final color = isAnswer
        ? triviaCorrectColor
        : isWrongChoice
        ? triviaWrongColor
        : null;
    final icon = isAnswer
        ? Icons.check_circle
        : isWrongChoice
        ? Icons.cancel
        : Icons.circle_outlined;

    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color?.withValues(alpha: 0.12),
        border: Border.all(color: color ?? Colors.black12),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Icon(icon, color: color ?? Colors.black26),
          const SizedBox(width: 12),
          Expanded(child: Text(option)),
        ],
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.game, required this.controller});

  final TriviaGameState game;
  final TriviaGameController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(Icons.emoji_events, size: 72, color: achievementColor),
        const SizedBox(height: 12),
        Text(
          l10n.triviaFinished,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.triviaScore(game.score),
          textAlign: TextAlign.center,
          style: textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(
          l10n.triviaResultSummary(game.correctAnswers, game.questions.length),
          textAlign: TextAlign.center,
          style: textTheme.titleMedium,
        ),
        if (game.newAchievements.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            l10n.triviaNewAchievements,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          for (final achievement in game.newAchievements)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.emoji_events, color: achievementColor),
              title: Text(achievementTexts(l10n, achievement).$1),
              subtitle: Text(achievementTexts(l10n, achievement).$2),
            ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: controller.start,
          child: Text(l10n.triviaPlayAgain),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.triviaBack),
        ),
      ],
    );
  }
}

/// Carga, datos insuficientes o error, con un botón opcional.
class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  /// Null: se muestra el indicador de carga.
  final IconData? icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final actionLabel = this.actionLabel;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon == null)
              const CircularProgressIndicator()
            else
              Icon(icon, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ],
        ),
      ),
    );
  }
}

/// All code challenges, like challenges.html of the website.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../models/practice.dart';
import '../../navigation.dart';
import '../../services/content_service.dart';
import '../../state/auth_controller.dart';
import '../../utils/highlight.dart';
import '../../config/tones.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/app_page.dart';
import '../../widgets/cards.dart';
import '../../widgets/page_loader.dart';
import '../../widgets/skeleton.dart';
import 'challenge_page.dart';

class ChallengesPage extends StatefulWidget {
  const ChallengesPage({super.key});

  @override
  State<ChallengesPage> createState() => _ChallengesPageState();
}

class _ChallengesPageState extends State<ChallengesPage> {
  CodeLanguage? _language; // null shows all

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthController>();
    final title = Theme.of(context).textTheme.titleLarge;
    bool isSolved(Challenge challenge) =>
        auth.practice.starsOf('challenge-${challenge.id}') > 0;

    return AppPage(
      active: AppTab.challenges,
      children: [
        PageLoader(
          load: () async {
            final stars = auth.practice.load(); // never fails
            final challenges = await ContentService(auth.api).challenges();
            await stars;
            return challenges;
          },
          skeleton: const ListSkeleton(cards: 4, cardHeight: 170),
          builder: (context, challenges, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHead(
                'Code challenges',
                text:
                    'Write real code and have it checked on the spot. '
                    '${challenges.where(isSolved).length} of '
                    '${challenges.length} solved.',
              ),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final language in [null, ...CodeLanguage.values])
                    Pill(
                      label: language?.label ?? 'All',
                      icon: language == null
                          ? 'all'
                          : courseIcon(language.slug),
                      isActive: language == _language,
                      onTap: () => setState(() => _language = language),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              for (final challenge in challenges)
                if (_language == null || challenge.language == _language)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ToneCard(
                      tone: challenge.language.tone,
                      minHeight: 170,
                      top: [
                        RoundIcon(courseIcon(challenge.language.slug)),
                        Text(challenge.language.label),
                        if (isSolved(challenge))
                          const Tag(
                            '✓ Solved',
                            background: AppColors.white,
                            color: AppColors.success,
                          ),
                      ],
                      bottom: [
                        Text(challenge.title, style: title),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              difficulties[challenge.difficulty] ?? '',
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 14,
                              ),
                            ),
                            Stars(
                              isSolved(challenge) ? challenge.difficulty : 0,
                              total: challenge.difficulty,
                            ),
                          ],
                        ),
                      ],
                      onTap: () => openPage(ChallengePage(challenge.id)),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

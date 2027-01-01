import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/nexaryx_colors.dart';
import '../../core/theme/nexaryx_theme.dart';
import '../../core/utils/link_launcher.dart';
import '../../core/widgets/animated_ui.dart';
import '../../core/widgets/design_system.dart';
import '../../data/models/story_models.dart';
import '../../state/app_controller.dart';
import '../gamification/gamification_controller.dart';
import 'stories_screen.dart';

/// Rich editorial reading experience for each real-world cybersecurity story,
/// complete with interactive 3-question awareness quiz and verified references.
class StoryDetailScreen extends StatefulWidget {
  const StoryDetailScreen({
    super.key,
    required this.controller,
    required this.story,
    this.gamificationController,
    this.onOpenUrl,
  });

  final AppController controller;
  final CyberStory story;
  final GamificationController? gamificationController;
  final Future<bool> Function(String url)? onOpenUrl;

  @override
  State<StoryDetailScreen> createState() => _StoryDetailScreenState();
}

class _StoryDetailScreenState extends State<StoryDetailScreen> {
  final Map<int, int> _selectedAnswers = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.markStoryRead(widget.story.id);
    });
  }

  Future<void> _openReference(String url) async {
    final opener = widget.onOpenUrl ?? LinkLauncher.openExternal;
    final ok = await opener(url);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controller.strings.openLinkFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final s = c.strings;
        final isAr = c.isAr;
        final story = widget.story;
        final saved = c.isStoryBookmarked(story.id);
        final related = c.relatedStories(story, limit: 3);

        return Scaffold(
          appBar: AppBar(
            title: Text(story.categoryLabel(isAr), overflow: TextOverflow.ellipsis),
            actions: [
              BookmarkBounceButton(
                saved: saved,
                tooltip: saved ? s.bookmarked : s.bookmark,
                onToggle: () => c.toggleStoryBookmark(story.id),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
            children: [
              // 1. Original 16:9 Cover Illustration
              StaggeredEntrance(
                index: 0,
                child: StoryCoverImage(
                  assetPath: story.imageAsset,
                  borderRadius: 22,
                ),
              ),
              const SizedBox(height: 16),

              // 2. Title, Organization, Date, Classification
              StaggeredEntrance(
                index: 1,
                child: NexaryxCard(
                  padding: const EdgeInsets.all(18),
                  borderColor: p.stroke,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StoryStatusBadges(story: story, strings: s),
                      const SizedBox(height: 12),
                      Text(
                        story.title(isAr),
                        style: TextStyle(
                          fontFamily: NexaryxTheme.displayFontOf(context),
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: p.text,
                          height: 1.38,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          _MetaItem(
                            icon: Icons.business_rounded,
                            label: story.organization(isAr),
                          ),
                          _MetaItem(
                            icon: Icons.calendar_today_rounded,
                            label: story.incidentDate,
                          ),
                          _MetaItem(
                            icon: Icons.schedule_rounded,
                            label: s.readingTimeMin(story.readingMinutes),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        story.summary(isAr),
                        style: TextStyle(color: p.sub, fontSize: 14, height: 1.65),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 3. Narrative Sections
              _SectionTextCard(
                icon: Icons.article_outlined,
                title: isAr ? 'ماذا حدث؟' : 'What happened?',
                body: story.whatHappened,
                accent: p.gold,
              ),
              const SizedBox(height: 12),
              _SectionTextCard(
                icon: Icons.route_rounded,
                title: isAr ? 'كيف حدثت الحادثة؟' : 'How did it happen?',
                body: story.howItHappened,
                accent: p.info,
              ),
              const SizedBox(height: 12),
              _SectionTextCard(
                icon: Icons.psychology_alt_rounded,
                title: isAr ? 'العامل البشري والثغرة التنظيمية' : 'What went wrong?',
                body: story.contributingFactors,
                accent: p.optional,
              ),
              const SizedBox(height: 12),
              _SectionTextCard(
                icon: Icons.analytics_outlined,
                title: isAr ? 'الأثر والتداعيات' : 'Impact',
                body: story.impact,
                accent: p.advanced,
              ),
              const SizedBox(height: 12),
              _SectionTextCard(
                icon: Icons.radar_rounded,
                title: isAr ? 'كيف اكتُشفت الحادثة وتُعامل معها؟' : 'Discovery & response',
                body: story.discoveryAndResponse,
                accent: p.essential,
              ),
              const SizedBox(height: 14),

              // 4. Key Facts Highlight Card
              _BulletCard(
                icon: Icons.lightbulb_outline_rounded,
                title: isAr ? 'حقائق مهمة' : 'Important facts',
                items: story.keyFacts,
                accent: p.gold,
                tinted: true,
              ),
              const SizedBox(height: 12),
              _BulletCard(
                icon: Icons.school_outlined,
                title: isAr ? 'الدروس المستفادة' : 'Lessons learned',
                items: story.lessonsLearned,
                accent: p.info,
              ),
              const SizedBox(height: 12),
              _BulletCard(
                icon: Icons.shield_outlined,
                title: isAr ? 'كيف تحمين نفسك؟' : 'How to stay protected',
                items: story.howToProtect,
                accent: p.essential,
              ),
              const SizedBox(height: 12),
              _BulletCard(
                icon: Icons.checklist_rounded,
                title: isAr ? 'قائمة تحقق عملية للوقاية' : 'Prevention checklist',
                items: story.preventionChecklist,
                accent: p.deepPurple,
              ),
              const SizedBox(height: 14),

              // 5. Practical Response Section
              _BulletCard(
                icon: Icons.flash_on_rounded,
                title: s.storyWhatWouldYouDo,
                items: story.whatWouldYouDo,
                accent: p.optional,
                tinted: true,
              ),
              const SizedBox(height: 18),

              // 6. Interactive Awareness Quiz
              if (story.quiz.isNotEmpty)
                _StoryQuizCard(
                  questions: story.quiz,
                  isAr: isAr,
                  selectedAnswers: _selectedAnswers,
                  title: s.storyQuizTitle,
                  retryLabel: s.storyQuizRetry,
                  scoreLabel: (score, total) => s.storyQuizScore(score, total),
                  onSelect: (qIdx, optIdx) {
                    if (_selectedAnswers.containsKey(qIdx)) return;
                    HapticFeedback.selectionClick();
                    setState(() => _selectedAnswers[qIdx] = optIdx);
                    if (_selectedAnswers.length == story.quiz.length) {
                      var score = 0;
                      for (var i = 0; i < story.quiz.length; i++) {
                        if (_selectedAnswers[i] == story.quiz[i].correctIndex) {
                          score++;
                        }
                      }
                      if (score * 2 >= story.quiz.length) {
                        widget.gamificationController?.recordQuizPassed(
                          quizId: 'story:${story.id}',
                          titleAr: story.titleAr,
                          titleEn: story.titleEn,
                        );
                      }
                    }
                  },
                  onReset: () {
                    HapticFeedback.selectionClick();
                    setState(_selectedAnswers.clear);
                  },
                ),

              // 7. Reliable References
              if (story.references.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(s.storySourcesTitle, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                NexaryxCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Material(
                    type: MaterialType.transparency,
                    borderRadius: BorderRadius.circular(22),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < story.references.length; i++) ...[
                          if (i > 0) const Divider(),
                          ListTile(
                            leading: Icon(Icons.open_in_new_rounded, color: p.gold, size: 20),
                            title: Text(
                              story.references[i].title(isAr),
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                            ),
                            subtitle: Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                LinkLauncher.hostLabel(story.references[i].url),
                                style: TextStyle(color: p.sub, fontSize: 12),
                              ),
                            ),
                            onTap: () => _openReference(story.references[i].url),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],

              // 8. Related Stories
              if (related.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(s.storyRelatedTitle, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                for (final item in related) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ScaleTap(
                      onTap: () {
                        Navigator.of(context).pushReplacement(
                          FadeSlideRoute<void>(
                            builder: (_) => StoryDetailScreen(
                              controller: c,
                              story: item,
                              gamificationController: widget.gamificationController,
                              onOpenUrl: widget.onOpenUrl,
                            ),
                          ),
                        );
                      },
                      child: NexaryxCard(
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 96,
                              child: StoryCoverImage(
                                assetPath: item.imageAsset,
                                borderRadius: 12,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title(isAr),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      height: 1.35,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.incidentDate} · ${s.readingTimeMin(item.readingMinutes)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: p.sub, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: p.gold),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.sub, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _SectionTextCard extends StatelessWidget {
  const _SectionTextCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return NexaryxCard(
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: NexaryxTheme.displayFontOf(context),
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            body.replaceAll('**', ''),
            style: TextStyle(
              fontFamily: NexaryxTheme.bodyFontOf(context),
              fontSize: 14.5,
              color: p.text.withValues(alpha: 0.9),
              height: 1.75,
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletCard extends StatelessWidget {
  const _BulletCard({
    required this.icon,
    required this.title,
    required this.items,
    required this.accent,
    this.tinted = false,
  });

  final IconData icon;
  final String title;
  final List<String> items;
  final Color accent;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    return NexaryxCard(
      padding: const EdgeInsets.all(17),
      gradient: tinted ? LinearGradient(colors: p.softGradient) : null,
      borderColor: tinted ? p.stroke : p.line,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: NexaryxTheme.displayFontOf(context),
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final item in items) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        fontFamily: NexaryxTheme.bodyFontOf(context),
                        fontSize: 14,
                        color: p.text,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StoryQuizCard extends StatelessWidget {
  const _StoryQuizCard({
    required this.questions,
    required this.isAr,
    required this.selectedAnswers,
    required this.title,
    required this.retryLabel,
    required this.scoreLabel,
    required this.onSelect,
    required this.onReset,
  });

  final List<StoryQuizQuestion> questions;
  final bool isAr;
  final Map<int, int> selectedAnswers;
  final String title;
  final String retryLabel;
  final String Function(int score, int total) scoreLabel;
  final void Function(int qIdx, int optIdx) onSelect;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    var score = 0;
    for (var i = 0; i < questions.length; i++) {
      if (selectedAnswers[i] == questions[i].correctIndex) score++;
    }
    final allAnswered = selectedAnswers.length == questions.length;

    return NexaryxCard(
      padding: const EdgeInsets.all(18),
      borderColor: p.stroke,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GradientMedallion(
                icon: Icons.quiz_rounded,
                colors: p.brandGradient,
                size: 40,
                iconSize: 20,
                radius: 12,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: NexaryxTheme.displayFontOf(context),
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (var qIdx = 0; qIdx < questions.length; qIdx++) ...[
            if (qIdx > 0) Divider(color: p.line, height: 26),
            _QuizQuestionBlock(
              index: qIdx,
              question: questions[qIdx],
              isAr: isAr,
              selectedIndex: selectedAnswers[qIdx],
              onSelect: (optIdx) => onSelect(qIdx, optIdx),
            ),
          ],
          if (allAnswered) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: p.softGradient),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.stroke),
              ),
              child: Column(
                children: [
                  Text(
                    scoreLabel(score, questions.length),
                    style: TextStyle(
                      fontFamily: NexaryxTheme.displayFontOf(context),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: p.deepPurple,
                    ),
                  ),
                  const SizedBox(height: 10),
                  NexaryxSecondaryButton(
                    label: retryLabel,
                    icon: Icons.refresh_rounded,
                    onPressed: onReset,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuizQuestionBlock extends StatelessWidget {
  const _QuizQuestionBlock({
    required this.index,
    required this.question,
    required this.isAr,
    required this.selectedIndex,
    required this.onSelect,
  });

  final int index;
  final StoryQuizQuestion question;
  final bool isAr;
  final int? selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    final options = question.options(isAr);
    final answered = selectedIndex != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${index + 1}. ${question.question(isAr)}',
          style: TextStyle(
            fontFamily: NexaryxTheme.labelFontOf(context),
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: p.text,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < options.length; i++) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _QuizOptionTile(
              label: options[i],
              isCorrect: i == question.correctIndex,
              isSelected: i == selectedIndex,
              answered: answered,
              onTap: answered ? null : () => onSelect(i),
            ),
          ),
        ],
        if (answered)
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: (selectedIndex == question.correctIndex ? p.essential : p.optional)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              question.explanation(isAr),
              style: TextStyle(color: p.text, fontSize: 12.8, height: 1.55),
            ),
          ),
      ],
    );
  }
}

class _QuizOptionTile extends StatelessWidget {
  const _QuizOptionTile({
    required this.label,
    required this.isCorrect,
    required this.isSelected,
    required this.answered,
    required this.onTap,
  });

  final String label;
  final bool isCorrect;
  final bool isSelected;
  final bool answered;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = NexaryxPalette.of(context);
    Color borderColor = p.line;
    Color bgColor = p.surface;
    IconData? icon;
    Color? iconColor;

    if (answered) {
      if (isCorrect) {
        borderColor = p.essential;
        bgColor = p.essential.withValues(alpha: 0.12);
        icon = Icons.check_circle_rounded;
        iconColor = p.essential;
      } else if (isSelected) {
        borderColor = p.advanced;
        bgColor = p.advanced.withValues(alpha: 0.12);
        icon = Icons.cancel_rounded;
        iconColor = p.advanced;
      }
    }

    return InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: borderColor, width: answered && (isCorrect || isSelected) ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: p.text,
                  fontSize: 13.3,
                  fontWeight: isSelected || (answered && isCorrect) ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 8),
              Icon(icon, size: 19, color: iconColor),
            ],
          ],
        ),
      ),
    );
  }
}

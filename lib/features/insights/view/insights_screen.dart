import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/widgets/book_cover_widget.dart';
import 'package:readme/core/widgets/pressable_scale.dart';
import 'package:readme/core/widgets/state_views.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/features/insights/cubit/insights_cubit.dart';
import 'package:readme/features/insights/cubit/insights_state.dart';
import 'package:readme/features/insights/utils/reading_analytics.dart';
import 'package:readme/features/insights/widgets/goal_ring_card.dart';
import 'package:readme/features/insights/widgets/reading_heatmap.dart';

/// Highlight palette mapped consistently across dots, stripes, and badges.
const Map<String, Color> _kHighlightColors = {
  'yellow': Color(0xFFE0B422),
  'green': Color(0xFF43A047),
  'blue': Color(0xFF2B82D9),
  'pink': Color(0xFFD85A8C),
  'purple': Color(0xFF8B5CC6),
};

const Map<String, String> _kHighlightLabels = {
  'yellow': 'Yellow',
  'green': 'Green',
  'blue': 'Blue',
  'pink': 'Pink',
  'purple': 'Purple',
};

/// Insights hub combining Reading Stats, Annotations (Highlights & Bookmarks),
/// and chronological Reading History.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<InsightsCubit>(
      create: (context) => InsightsCubit(
        vaultRepo: context.read<VaultRepository>(),
      ),
      child: const _InsightsView(),
    );
  }
}

class _InsightsView extends StatefulWidget {
  const _InsightsView();

  @override
  State<_InsightsView> createState() => _InsightsViewState();
}

class _InsightsViewState extends State<_InsightsView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _exportMarkdown(BuildContext context) async {
    final cubit = context.read<InsightsCubit>();
    final result = await cubit.exportNotesToVault();
    if (!context.mounted) return;

    final message = result.savedToVault
        ? 'Notes copied to clipboard and saved to ${result.vaultFileName}.'
        : result.vaultError != null
            ? 'Copied to clipboard (vault save skipped: ${result.vaultError}).'
            : 'Notes copied to clipboard as Markdown.';

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDeleteAnnotation(
    BuildContext context,
    InsightsAnnotationItem item,
  ) async {
    final cubit = context.read<InsightsCubit>();
    final kindLabel = item.isHighlight ? 'highlight' : 'bookmark';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Delete $kindLabel?'),
          content: Text(
            'This removes the $kindLabel from "${item.book.title}" and updates your vault sidecar.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    HapticFeedback.mediumImpact();
    if (item.isHighlight) {
      await cubit.deleteHighlight(item.book.bookId, item.id);
    } else {
      await cubit.deleteBookmark(item.book.bookId, item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          BlocBuilder<InsightsCubit, InsightsState>(
            buildWhen: (prev, curr) => prev.activeTab != curr.activeTab,
            builder: (context, state) {
              if (state.activeTab != InsightsTab.annotations) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: 'Export notes to Markdown',
                onPressed: () => unawaited(_exportMarkdown(context)),
                icon: const Icon(Icons.ios_share_rounded),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<InsightsCubit, InsightsState>(
        builder: (context, state) {
          if (state.isLoading && state.stats == null) {
            return const LoadingStateView(label: 'Computing reading insights…');
          }
          if (state.error != null && state.stats == null) {
            return ErrorStateView(message: state.error!);
          }

          return SafeArea(
            top: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 780),
                      child: SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<InsightsTab>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment<InsightsTab>(
                              value: InsightsTab.stats,
                              label: Text('Stats'),
                            ),
                            ButtonSegment<InsightsTab>(
                              value: InsightsTab.annotations,
                              label: Text('Notes'),
                            ),
                            ButtonSegment<InsightsTab>(
                              value: InsightsTab.history,
                              label: Text('History'),
                            ),
                          ],
                          selected: {state.activeTab},
                          onSelectionChanged: (selection) {
                            if (selection.isEmpty) return;
                            HapticFeedback.selectionClick();
                            context
                                .read<InsightsCubit>()
                                .setTab(selection.first);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: state.activeTab.index,
                    children: [
                      _StatsTab(state: state),
                      _AnnotationsTab(
                        state: state,
                        searchController: _searchController,
                        onExport: () => unawaited(_exportMarkdown(context)),
                        onDelete: (item) =>
                            unawaited(_confirmDeleteAnnotation(context, item)),
                      ),
                      _HistoryTab(state: state),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// =============================================================================
// Stats Tab
// =============================================================================

class _StatsTab extends StatelessWidget {
  const _StatsTab({required this.state});

  final InsightsState state;

  @override
  Widget build(BuildContext context) {
    final stats = state.stats;
    if (stats == null) {
      return const LoadingStateView(label: 'Preparing stats…');
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final formatEntries = stats.formatCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Side-by-side Goal Rings.
              LayoutBuilder(
                builder: (context, constraints) {
                  final stackVertically =
                      constraints.maxWidth < 290 || textScale > 1.75;
                  final todayCard = GoalRingCard(
                    title: 'Today',
                    valueLabel: '${stats.todayMinutes}m',
                    targetLabel:
                        '${stats.todayMinutes} / ${stats.dailyGoalMinutes} min goal',
                    progress: stats.dailyGoalProgress,
                    color: colors.primary,
                  );
                  final yearCard = GoalRingCard(
                    title: '${stats.referenceDate.year} Goal',
                    valueLabel: '${stats.booksFinishedThisYear}',
                    targetLabel:
                        '${stats.booksFinishedThisYear} / ${stats.yearlyGoalBooks} books',
                    progress: stats.yearlyGoalProgress,
                    color: colors.tertiary,
                  );

                  if (stackVertically) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        todayCard,
                        const SizedBox(height: 12),
                        yearCard,
                      ],
                    );
                  }
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: todayCard),
                        const SizedBox(width: 12),
                        Expanded(child: yearCard),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // 2x2 KPI grid.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _KpiTile(
                        icon: Icons.local_fire_department_rounded,
                        iconColor: const Color(0xFFE06D2B),
                        label: 'Current Streak',
                        value: '${stats.currentStreakDays}d',
                        hint: stats.currentStreakDays == 1 ? '1 day' : 'days',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiTile(
                        icon: Icons.emoji_events_rounded,
                        iconColor: const Color(0xFFC9971C),
                        label: 'Longest Streak',
                        value: '${stats.longestStreakDays}d',
                        hint: 'Personal best',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _KpiTile(
                        icon: Icons.schedule_rounded,
                        iconColor: colors.primary,
                        label: 'Total Time',
                        value: ReadingAnalytics.formatMinutes(
                          stats.allTimeMinutes,
                        ),
                        hint:
                            '${ReadingAnalytics.formatMinutes(stats.thisMonthMinutes)} this month',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _KpiTile(
                        icon: Icons.menu_book_rounded,
                        iconColor: colors.secondary,
                        label: 'Pages Read',
                        value: '${stats.totalPagesRead}',
                        hint: stats.averagePagesPerHour > 0
                            ? '${stats.averagePagesPerHour.round()} pg/hr avg'
                            : 'Keep reading',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Heatmap card.
              ReadingHeatmap(
                dailyMinutes: stats.dailyMinutes,
                dailyGoalMinutes: stats.dailyGoalMinutes,
                referenceDate: stats.referenceDate,
              ),
              const SizedBox(height: 16),

              // Last 7 days bar chart.
              WeeklyBarChart(
                points: stats.last7Days,
                dailyGoalMinutes: stats.dailyGoalMinutes,
              ),
              const SizedBox(height: 16),

              // Format breakdown.
              if (formatEntries.isNotEmpty) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Library Breakdown',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final entry in formatEntries)
                              Chip(
                                avatar: Icon(
                                  Icons.auto_stories_outlined,
                                  size: 16,
                                  color: colors.primary,
                                ),
                                label: Text(
                                  '${entry.key.label} · ${entry.value}',
                                  style: const TextStyle(
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Finished this year horizontal strip.
              if (stats.finishedBooksThisYear.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Finished in ${stats.referenceDate.year}',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        '${stats.booksFinishedThisYear} '
                        '${stats.booksFinishedThisYear == 1 ? 'book' : 'books'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 176,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: stats.finishedBooksThisYear.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final book = stats.finishedBooksThisYear[index];
                      return _FinishedBookItem(
                        book: book,
                        coverPath: state.coverPaths[book.bookId],
                        onTap: () => context.push('/book/${book.bookId}'),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.hint,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FinishedBookItem extends StatelessWidget {
  const _FinishedBookItem({
    required this.book,
    required this.coverPath,
    required this.onTap,
  });

  final BookRecord book;
  final String? coverPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 96,
      child: PressableScale(
        onPressed: onTap,
        haptic: true,
        minTouchTarget: false,
        semanticLabel: 'Open ${book.title}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCoverWidget(
              book: book,
              coverFilePath: coverPath,
              width: 96,
              height: 138,
              showFormatBadge: true,
            ),
            const SizedBox(height: 6),
            Text(
              book.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Notes (Highlights & Bookmarks) Tab
// =============================================================================

class _AnnotationsTab extends StatelessWidget {
  const _AnnotationsTab({
    required this.state,
    required this.searchController,
    required this.onExport,
    required this.onDelete,
  });

  final InsightsState state;
  final TextEditingController searchController;
  final VoidCallback onExport;
  final ValueChanged<InsightsAnnotationItem> onDelete;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InsightsCubit>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final items = state.filteredAnnotations;

    final hasFilters = state.searchQuery.trim().isNotEmpty ||
        state.colorFilter != null ||
        state.annotationType != AnnotationFilterType.all ||
        state.bookIdFilter != null;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: searchController,
                    onChanged: cubit.setSearchQuery,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search quotes, notes, books…',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: state.searchQuery.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                searchController.clear();
                                cubit.setSearchQuery('');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected:
                            state.annotationType == AnnotationFilterType.all,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          cubit.setAnnotationType(AnnotationFilterType.all);
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Highlights'),
                        selected: state.annotationType ==
                            AnnotationFilterType.highlights,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          cubit.setAnnotationType(
                            AnnotationFilterType.highlights,
                          );
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Bookmarks'),
                        selected: state.annotationType ==
                            AnnotationFilterType.bookmarks,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          cubit.setAnnotationType(
                            AnnotationFilterType.bookmarks,
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final entry in _kHighlightColors.entries)
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 4,
                                  ),
                                  child: _ColorFilterDot(
                                    color: entry.value,
                                    label: _kHighlightLabels[entry.key] ??
                                        entry.key,
                                    selected: state.colorFilter == entry.key,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      cubit.setColorFilter(entry.key);
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonalIcon(
                        onPressed: onExport,
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('Export'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? EmptyStateView(
                      icon: Icons.edit_note_rounded,
                      title: hasFilters
                          ? 'No matching notes'
                          : 'No notes yet',
                      subtitle: hasFilters
                          ? 'Try clearing your search or color filter.'
                          : 'Highlight passages or save bookmarks while reading to collect them here.',
                      actionLabel: hasFilters ? 'Clear filters' : null,
                      onAction: hasFilters
                          ? () {
                              searchController.clear();
                              cubit.clearAnnotationFilters();
                            }
                          : null,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _AnnotationCard(
                          item: item,
                          dateColor: colors.onSurfaceVariant,
                          onTap: () => context.push(
                            '/reader/${item.book.bookId}',
                            extra: item.location,
                          ),
                          onDelete: () => onDelete(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorFilterDot extends StatelessWidget {
  const _ColorFilterDot({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Filter $label highlights',
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Center(
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? colors.onSurface : Colors.transparent,
                    width: 2.2,
                  ),
                ),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnnotationCard extends StatelessWidget {
  const _AnnotationCard({
    required this.item,
    required this.dateColor,
    required this.onTap,
    required this.onDelete,
  });

  final InsightsAnnotationItem item;
  final Color dateColor;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dateFmt = DateFormat('MMM d, y');
    final highlight = item.highlight;
    final bookmark = item.bookmark;

    final stripeColor = highlight != null
        ? (_kHighlightColors[highlight.color] ?? _kHighlightColors['yellow']!)
        : colors.primary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4.5, color: stripeColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.book.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        item.chapterTitle.isNotEmpty
                                            ? item.chapterTitle
                                            : item.location.displayLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    if (!item.isHighlight)
                                      Icon(
                                        Icons.bookmark_rounded,
                                        size: 14,
                                        color: colors.primary,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            onPressed: onDelete,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (highlight != null) ...[
                        Text(
                          '“${highlight.selectedText.trim()}”',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontFamily: 'Serif',
                            fontStyle: FontStyle.italic,
                            height: 1.45,
                          ),
                        ),
                        if (highlight.note.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: colors.outlineVariant,
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              highlight.note.trim(),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ] else if (bookmark != null) ...[
                        Text(
                          bookmark.label.trim().isNotEmpty
                              ? bookmark.label.trim()
                              : 'Saved bookmark at ${bookmark.location.displayLabel}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${dateFmt.format(item.createdAt.toLocal())} · ${item.location.displayLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: dateColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: colors.primary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// History Tab
// =============================================================================

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({required this.state});

  final InsightsState state;

  @override
  Widget build(BuildContext context) {
    final sessions = state.recentSessions;
    if (sessions.isEmpty) {
      return const EmptyStateView(
        icon: Icons.history_rounded,
        title: 'No reading sessions yet',
        subtitle: 'Open a book and read for a minute to start logging history.',
      );
    }

    final today = ReadingAnalytics.localDay(DateTime.now());
    final yesterday = ReadingAnalytics.addDays(today, -1);
    final weekStart =
        ReadingAnalytics.addDays(today, -(today.weekday - DateTime.monday));

    final groups = <String, List<({ReadingSessionRecord session, BookRecord book})>>{
      'Today': [],
      'Yesterday': [],
      'This Week': [],
      'Earlier': [],
    };

    for (final entry in sessions) {
      final day = ReadingAnalytics.localDay(entry.session.startedAt);
      if (day == today) {
        groups['Today']!.add(entry);
      } else if (day == yesterday) {
        groups['Yesterday']!.add(entry);
      } else if (!day.isBefore(weekStart)) {
        groups['This Week']!.add(entry);
      } else {
        groups['Earlier']!.add(entry);
      }
    }

    final visibleGroups = [
      for (final g in groups.entries)
        if (g.value.isNotEmpty) g,
    ];

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          itemCount: visibleGroups.length,
          itemBuilder: (context, groupIndex) {
            final group = visibleGroups[groupIndex];
            return Padding(
              padding: EdgeInsets.only(top: groupIndex == 0 ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Text(
                      group.key,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < group.value.length; i++) ...[
                          if (i > 0) const Divider(indent: 72),
                          _SessionHistoryTile(
                            session: group.value[i].session,
                            book: group.value[i].book,
                            coverPath:
                                state.coverPaths[group.value[i].book.bookId],
                            showDate: group.key == 'This Week' ||
                                group.key == 'Earlier',
                            onTapDetails: () => context.push(
                              '/book/${group.value[i].book.bookId}',
                            ),
                            onTapRead: () => context.push(
                              '/reader/${group.value[i].book.bookId}',
                              extra: group.value[i].book.location,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SessionHistoryTile extends StatelessWidget {
  const _SessionHistoryTile({
    required this.session,
    required this.book,
    required this.coverPath,
    required this.showDate,
    required this.onTapDetails,
    required this.onTapRead,
  });

  final ReadingSessionRecord session;
  final BookRecord book;
  final String? coverPath;
  final bool showDate;
  final VoidCallback onTapDetails;
  final VoidCallback onTapRead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final localStart = session.startedAt.toLocal();
    final timeLabel = showDate
        ? '${DateFormat('MMM d').format(localStart)} · ${DateFormat.jm().format(localStart)}'
        : DateFormat.jm().format(localStart);

    final durationLabel =
        ReadingAnalytics.formatDurationSeconds(session.durationSeconds);

    final deltaParts = <String>[durationLabel];
    if (session.pagesDelta > 0) {
      deltaParts.add('+${session.pagesDelta} pg');
    } else if (session.progressDelta > 0.005) {
      deltaParts.add('+${(session.progressDelta * 100).round()}%');
    }

    return InkWell(
      onTap: onTapDetails,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            BookCoverWidget(
              book: book,
              coverFilePath: coverPath,
              width: 44,
              height: 62,
              showFormatBadge: false,
              borderRadius: const BorderRadius.all(Radius.circular(6)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    deltaParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    timeLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Continue reading',
              onPressed: onTapRead,
              icon: Icon(
                Icons.play_circle_outline_rounded,
                color: colors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// The Timeline sheet: the task tree the agent keeps (DSH 0.3 `dsh-timeline`)
<<<<<<< HEAD
// under an overview of the plan, and the timed reports on a rail. It follows
// the session live; editing the plan stays with the agent.
=======
// under an overview of the plan, and the chronicle (时间脉络): reports, task
// updates and discussions on one axis. A task or a report opens on a page of
// its own inside the sheet. It follows the session live; editing the plan
// stays with the agent.
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d

import 'package:dsh_client/dsh_client.dart'
    show TimelineAnnotation, TimelineControlReceipt, TimelineIntent, TimelinePriority;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../feel/feel.dart';
import '../../../l10n/l10n.dart';
import '../../../state/session_detail_state.dart';
import '../../../state/timeline_actions.dart';
<<<<<<< HEAD
import '../../../state/timeline_state.dart';
import '../../common/app_sheet.dart';
import '../../common/brief_notice.dart';
import '../../common/expand_reveal.dart';
import '../../common/fade_in.dart';
import '../../common/list_page_row.dart';
import '../../common/segmented_pill.dart';
import '../../common/sheet_title_bar.dart';
import '../../forum/forum_widgets.dart' show forumAgo;
import '../../theme/app_icons.dart';
import '../../theme/theme.dart';
import 'timeline_bar.dart';

Future<void> showTimelineSheet(BuildContext context, String sessionId) =>
    showAppSheet<void>(context, heightFactor: 0.88, builder: (_) => TimelineSheet(sessionId: sessionId));

enum _Tab { tasks, reports }
=======
import '../../../state/timeline_chronicle.dart';
import '../../../state/timeline_state.dart';
import '../../common/app_sheet.dart';
import '../../common/brief_notice.dart';
import '../../common/capsule_chip.dart';
import '../../common/expand_reveal.dart';
import '../../common/fade_in.dart';
import '../../common/edge_fade.dart' show HorizontalEdgeFade;
import '../../common/list_page_row.dart';
import '../../common/pressable.dart';
import '../../common/scroll_edge_fade.dart';
import '../../common/segmented_pill.dart';
import '../../common/sheet_navigator.dart';
import '../../common/sheet_title_bar.dart';
import '../../common/smooth_size.dart';
import '../../forum/forum_widgets.dart' show forumAgo;
import '../../theme/app_icons.dart';
import '../../theme/theme.dart';
import '../run_info.dart' show formatSpan;
import 'timeline_bar.dart';

part 'timeline_chronicle_view.dart';
part 'timeline_detail.dart';

Future<void> showTimelineSheet(BuildContext context, String sessionId) =>
    showAppSheet<void>(context, heightFactor: 0.88, builder: (_) => TimelineSheet(sessionId: sessionId));

enum _Tab { tasks, chronicle }
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d

const _inset = SheetTitleBar.inset;

/// How far each level of the tree steps in.
const _indent = 22.0;

/// Where a row's status glyph is centred: from the row's top, and from the
/// left of its own level (the row's inset of 4, then half the 18 glyph slot).
const _glyphY = 19.0;
const _glyphX = 13.0;

String _ago(int millis) => millis <= 0 ? '' : forumAgo(DateTime.fromMillisecondsSinceEpoch(millis));

String _count(double value) => value == value.roundToDouble() ? '${value.round()}' : value.toStringAsFixed(1);

<<<<<<< HEAD
class TimelineSheet extends ConsumerStatefulWidget {
=======
String _pct(double value) => '${(value * 100).round()}%';

/// What the sheet keeps while a task or report page covers it, so coming
/// back finds the same tab, filter and open rows.
class _Memory {
  _Tab tab = _Tab.tasks;
  ChronicleFilter filter = ChronicleFilter.all;

  /// Leaves with their details open.
  final open = <String>{};

  /// Groups folded shut; finished groups start that way.
  Set<String>? folded;

  /// Overview parts read in full: `facts`, `notes`.
  final overview = <String>{};

  /// Chronicle cards read in full, and reports showing the ones they sum up.
  final read = <String>{};
  final rollups = <String>{};

  /// The task being worked on was brought into view once already.
  bool scrolled = false;
}

/// The sheet: its own stack of pages, the tabs at the root.
class TimelineSheet extends StatefulWidget {
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
  const TimelineSheet({super.key, required this.sessionId});

  final String sessionId;

  @override
<<<<<<< HEAD
  ConsumerState<TimelineSheet> createState() => _TimelineSheetState();
}

class _TimelineSheetState extends ConsumerState<TimelineSheet> {
  _Tab _tab = _Tab.tasks;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final view = ref.watch(sessionPanelsProvider(widget.sessionId).select((p) => p.timeline));
    final tree = view?.shown;
    final reports = [...?view?.reports]..sort((a, b) => b.end.compareTo(a.end));
    final tab = reports.isEmpty ? _Tab.tasks : _tab;
=======
  State<TimelineSheet> createState() => _TimelineSheetState();
}

class _TimelineSheetState extends State<TimelineSheet> {
  final _memory = _Memory();

  @override
  Widget build(BuildContext context) => SheetNavigator(
    root: (_) => _Home(sessionId: widget.sessionId, memory: _memory),
  );
}

void _openTask(BuildContext context, String sessionId, String tree, String task) {
  Feel.tick();
  SheetNavigator.of(context).push((_) => _TaskDetail(sessionId: sessionId, treeId: tree, taskId: task));
}

void _openReport(BuildContext context, String sessionId, String report) {
  Feel.tick();
  SheetNavigator.of(context).push((_) => _ReportDetail(sessionId: sessionId, reportId: report));
}

class _Home extends ConsumerStatefulWidget {
  const _Home({required this.sessionId, required this.memory});

  final String sessionId;
  final _Memory memory;

  @override
  ConsumerState<_Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<_Home> {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final memory = widget.memory;
    final view = ref.watch(sessionPanelsProvider(widget.sessionId).select((p) => p.timeline));
    final tree = view?.shown;
    final entries = view == null ? 0 : buildChronicle(view, ChronicleFilter.all).counts[ChronicleFilter.all]!;
    final tab = entries == 0 && view?.error == null ? _Tab.tasks : memory.tab;
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
    final leaves = tree == null ? 0 : (measureTimeline(tree)[null]?.leaves.values.fold(0, (a, b) => a + b) ?? 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitleBar(l10n.chatTimeline),
<<<<<<< HEAD
        if (reports.isNotEmpty)
=======
        if (entries > 0 || view?.error != null)
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
          Padding(
            padding: const EdgeInsets.fromLTRB(_inset, 0, _inset, 10),
            child: SegmentedPill<_Tab>(
              segments: [
                PillSegment(_Tab.tasks, leaves > 0 ? '${l10n.chatTimelineTasks} $leaves' : l10n.chatTimelineTasks),
<<<<<<< HEAD
                PillSegment(_Tab.reports, '${l10n.chatTimelineReports} ${reports.length}'),
=======
                PillSegment(
                  _Tab.chronicle,
                  entries > 0 ? '${l10n.chatTimelineChronicle} $entries' : l10n.chatTimelineChronicle,
                ),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
              ],
              selected: tab,
              onChanged: (value) {
                Feel.tick();
<<<<<<< HEAD
                setState(() => _tab = value);
=======
                setState(() => memory.tab = value);
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
              },
            ),
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.standard),
            switchInCurve: AppMotion.enter,
            switchOutCurve: AppMotion.exit,
            transitionBuilder: (child, animation) {
<<<<<<< HEAD
              // Tasks come in from the left, reports from the right.
=======
              // Tasks come in from the left, the chronicle from the right.
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
              final from = child.key == const ValueKey(_Tab.tasks) ? -0.04 : 0.04;
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(begin: Offset(from, 0), end: Offset.zero).animate(animation),
                  child: child,
                ),
              );
            },
            child: switch (tab) {
              _Tab.tasks when tree == null => Center(
                key: const ValueKey(_Tab.tasks),
                child: Text(l10n.chatTimelineEmpty, style: TextStyle(color: DshColors.of(context).textTertiary)),
              ),
              _Tab.tasks => _TaskTree(
                key: const ValueKey(_Tab.tasks),
                tree: tree!,
<<<<<<< HEAD
                asks: reports.firstOrNull?.userActions ?? const [],
                notes: view?.annotations ?? const [],
                sessionId: widget.sessionId,
              ),
              _Tab.reports => _Reports(key: const ValueKey(_Tab.reports), reports: reports),
=======
                view: view!,
                sessionId: widget.sessionId,
                memory: memory,
              ),
              _Tab.chronicle => _ChronicleView(
                key: const ValueKey(_Tab.chronicle),
                view: view!,
                sessionId: widget.sessionId,
                memory: memory,
              ),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
            },
          ),
        ),
      ],
    );
  }
}

// ── Tasks ────────────────────────────────────────────────────────────────────

/// A row of the flattened tree and what its connectors need to know.
typedef _Line = ({
  TimelineTask task,
  int depth,

  /// For each level above the parent's, whether that branch carries on below this row.
  List<bool> trail,

  /// The last of its siblings: its elbow ends here.
  bool last,
  bool group,

  /// Under a folded group.
  bool hidden,
});

<<<<<<< HEAD
class _TaskTree extends ConsumerStatefulWidget {
  const _TaskTree({super.key, required this.tree, required this.asks, required this.notes, required this.sessionId});

  final TimelineTree tree;

  /// What the latest report asks of the person.
  final List<String> asks;
  final List<TimelineAnnotation> notes;
  final String sessionId;
=======
/// Each task's part of its parent's weight, 0–1.
Map<String, double> _shares(TimelineTree tree) {
  final shares = <String, double>{};
  for (final parent in {null, ...tree.tasks.map((t) => t.id)}) {
    final siblings = tree.childrenOf(parent);
    final sum = siblings.fold(0.0, (a, t) => a + t.timeShare);
    for (final task in siblings) {
      shares[task.id] = sum > 0 ? task.timeShare / sum : 0;
    }
  }
  return shares;
}

class _TaskTree extends ConsumerStatefulWidget {
  const _TaskTree({super.key, required this.tree, required this.view, required this.sessionId, required this.memory});

  final TimelineTree tree;
  final TimelineView view;
  final String sessionId;
  final _Memory memory;
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d

  @override
  ConsumerState<_TaskTree> createState() => _TaskTreeState();
}

class _TaskTreeState extends ConsumerState<_TaskTree> {
<<<<<<< HEAD
  /// Details open on these leaves.
  final _open = <String>{};

  /// Groups folded shut; finished groups start that way.
  late final Set<String> _folded = {
=======
  final _current = GlobalKey();

  _Memory get _m => widget.memory;

  Set<String> get _folded => _m.folded ??= {
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
    for (final MapEntry(:key, :value) in measureTimeline(widget.tree).entries)
      if (key != null && value.status == 'done' && widget.tree.childrenOf(key).isNotEmpty) key,
  };

<<<<<<< HEAD
  final _current = GlobalKey();

  @override
  void initState() {
    super.initState();
=======
  @override
  void initState() {
    super.initState();
    if (_m.scrolled) return;
    _m.scrolled = true;
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
    // Bring the task being worked on into view, if the tree runs past the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _current.currentContext;
      if (!mounted || row == null || !row.mounted) return;
      Scrollable.ensureVisible(
        row,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: AppMotion.of(context, AppMotion.slow),
        curve: AppMotion.glide,
      );
    });
  }

  void _toggle(Set<String> set, String id) {
    Feel.tick();
    setState(() => set.contains(id) ? set.remove(id) : set.add(id));
  }

<<<<<<< HEAD
  /// Pause or resume, a note, or a priority for the plan ([task] null) or a
  /// task: [choice] when a button named it, else picked from a sheet.
  Future<void> _act(TimelineTask? task, String status, [_Choice? choice]) async {
    Feel.tick();
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.maybeOf(context);
    choice ??= await showAppSheet<_Choice>(
      context,
      builder: (_) => _ActionsSheet(tree: widget.tree, task: task, status: status),
    );
    if (choice == null || !mounted) return;
    final editor = TimelineEditor(ref, widget.sessionId);
    String said(TimelineSent sent, String ok) => switch (sent) {
      TimelineSent.sent => ok,
      TimelineSent.savedOnly => l10n.chatTimelineSavedOnly,
      TimelineSent.unavailable => l10n.chatTimelineUnavailable,
    };
    try {
      switch (choice) {
        case _Control(:final intent):
          final sent = await editor.control(widget.tree, task, intent);
          messenger?.showBriefNotice(said(sent, l10n.chatTimelineAsked));
        case _Note():
          final text = await showAppSheet<String>(
            context,
            isScrollControlled: true,
            builder: (_) => _NoteComposer(about: task?.title ?? widget.tree.title),
          );
          if (text == null || !mounted) return;
          final sent = await editor.note(widget.tree, task, text);
          messenger?.showBriefNotice(said(sent, l10n.chatTimelineNoted));
        case _Priority(:final priority):
          if (await editor.priority(widget.tree, task!, priority) == null) {
            messenger?.showBriefNotice(l10n.chatTimelineUnavailable);
          }
      }
    } catch (_) {
      messenger?.showBriefNotice(l10n.chatTimelineEditFailed);
    }
  }

=======
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
  @override
  Widget build(BuildContext context) {
    final tree = widget.tree;
    final editable = ref.watch(timelineEditableProvider);
    final measures = measureTimeline(tree);
<<<<<<< HEAD
=======
    final folded = _folded;
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
    final lines = <_Line>[];
    void walk(String? parent, int depth, List<bool> trail, bool hidden) {
      final children = tree.childrenOf(parent);
      for (final (i, task) in children.indexed) {
        final last = i == children.length - 1;
        final group = tree.childrenOf(task.id).isNotEmpty;
        lines.add((task: task, depth: depth, trail: trail, last: last, group: group, hidden: hidden));
<<<<<<< HEAD
        walk(task.id, depth + 1, [...trail, !last], hidden || _folded.contains(task.id));
=======
        walk(task.id, depth + 1, [...trail, !last], hidden || folded.contains(task.id));
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
      }
    }

    walk(null, 0, const [], false);
    final working = tree.working;
    final current = working.firstOrNull?.id;
<<<<<<< HEAD
    final shares = <String, double>{};
    for (final parent in {null, ...tree.tasks.map((t) => t.id)}) {
      final siblings = tree.childrenOf(parent);
      final sum = siblings.fold(0.0, (a, t) => a + t.timeShare);
      for (final task in siblings) {
        shares[task.id] = sum > 0 ? task.timeShare / sum : 0;
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(_inset, 4, _inset, 40),
      children: [
        FadeSlideIn(
          child: _Overview(
            tree: tree,
            measure: measures[null],
            working: working,
            asks: widget.asks,
            notes: [
              for (final note in widget.notes)
                if (note.target.kind == 'tree' && note.target.treeId == tree.id) note,
            ],
            onActions: editable ? () => _act(null, measures[null]?.status ?? 'pending') : null,
          ),
        ),
        const SizedBox(height: 18),
        for (final (i, line) in lines.indexed)
          FadeSlideIn(
            key: ValueKey(line.task.id),
            index: i + 1,
            child: ExpandReveal(
              open: !line.hidden,
              child: _TaskRow(
                key: line.task.id == current ? _current : null,
                line: line,
                measure: measures[line.task.id],
                share: shares[line.task.id] ?? 0,
                current: line.task.id == current,
                open: line.group ? !_folded.contains(line.task.id) : _open.contains(line.task.id),
                notes: [
                  for (final note in widget.notes)
                    if (note.target.treeId == tree.id && note.target.taskId == line.task.id) note,
                ],
                onTap: () => _toggle(line.group ? _folded : _open, line.task.id),
                onAct: editable
                    ? ([choice]) => _act(line.task, measures[line.task.id]?.status ?? line.task.status, choice)
                    : null,
              ),
            ),
          ),
      ],
=======
    final shares = _shares(tree);
    final notes = widget.view.annotations;
    final reports = [...widget.view.reports]..sort((a, b) => b.end.compareTo(a.end));
    return ScrollEdgeFade(
      child: ListView(
        key: const PageStorageKey('timeline-tasks'),
        padding: const EdgeInsets.fromLTRB(_inset, 4, _inset, 40),
        children: [
          FadeSlideIn(
            child: _Overview(
              tree: tree,
              measure: measures[null],
              working: working,
              asks: reports.where((r) => !r.quiet).firstOrNull?.userActions ?? const [],
              notes: [
                for (final note in notes)
                  if (note.target.kind == 'tree' && note.target.treeId == tree.id) note,
              ],
              memory: _m,
              onActions: editable
                  ? () => _act(context, ref, widget.sessionId, tree, null, measures[null]?.status ?? 'pending')
                  : null,
              onTask: (task) => _openTask(context, widget.sessionId, tree.id, task.id),
            ),
          ),
          const SizedBox(height: 18),
          for (final (i, line) in lines.indexed)
            FadeSlideIn(
              key: ValueKey(line.task.id),
              index: i + 1,
              child: ExpandReveal(
                open: !line.hidden,
                child: _TaskRow(
                  key: line.task.id == current ? _current : null,
                  line: line,
                  measure: measures[line.task.id],
                  share: shares[line.task.id] ?? 0,
                  current: line.task.id == current,
                  open: line.group ? !folded.contains(line.task.id) : _m.open.contains(line.task.id),
                  notes: [
                    for (final note in notes)
                      if (note.target.treeId == tree.id && note.target.taskId == line.task.id) note,
                  ],
                  onTap: () => _toggle(line.group ? folded : _m.open, line.task.id),
                  onOpen: () => _openTask(context, widget.sessionId, tree.id, line.task.id),
                  onAct: editable
                      ? ([choice]) => _act(
                          context,
                          ref,
                          widget.sessionId,
                          tree,
                          line.task,
                          measures[line.task.id]?.status ?? line.task.status,
                          choice,
                        )
                      : null,
                ),
              ),
            ),
        ],
      ),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
    );
  }
}

/// The plan at a glance: a ring of the four parts round the percentage, the
/// title and description, the bar with a legend of counts, then what is
/// being worked on and what is stuck. A faint glow sits behind the ring.
<<<<<<< HEAD
class _Overview extends StatelessWidget {
=======
/// The facts and the notes open in full on a tap.
class _Overview extends StatefulWidget {
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
  const _Overview({
    required this.tree,
    required this.measure,
    required this.working,
    required this.asks,
    required this.notes,
<<<<<<< HEAD
=======
    required this.memory,
    required this.onTask,
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
    this.onActions,
  });

  final TimelineTree tree;
  final TimelineMeasure? measure;
  final List<TimelineTask> working;
  final List<String> asks;

  /// Notes left on the whole plan.
  final List<TimelineAnnotation> notes;
<<<<<<< HEAD
=======
  final _Memory memory;
  final ValueChanged<TimelineTask> onTask;
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d

  /// Pause or resume the plan, or leave a note; null where it cannot be changed.
  final VoidCallback? onActions;

  @override
<<<<<<< HEAD
=======
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends State<_Overview> {
  void _toggle(String part) {
    Feel.tick();
    final open = widget.memory.overview;
    setState(() => open.contains(part) ? open.remove(part) : open.add(part));
  }

  @override
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dsh = DshColors.of(context);
<<<<<<< HEAD
    final m = measure;
=======
    final tree = widget.tree;
    final working = widget.working;
    final asks = widget.asks;
    final notes = widget.notes;
    final m = widget.measure;
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
    final parts = m?.parts ?? const <String, double>{};
    final progress = m?.progress ?? 0;
    final finished = progress >= 1;
    final total = m?.leaves.values.fold(0, (a, b) => a + b) ?? 0;
    final small = theme.textTheme.labelSmall!.copyWith(color: dsh.textTertiary);
    final labels = {
      'done': l10n.chatTimelineDone,
      'active': l10n.chatTimelineActive,
      'pending': l10n.chatTimelinePending,
      'blocked': l10n.chatTimelineBlocked,
    };
    final blocked = [
      for (final task in tree.tasks)
        if (task.status == 'blocked') task,
    ];
    final updated = _ago(tree.updatedAt);
    final accent = finished ? dsh.success : colors.primary;
<<<<<<< HEAD
=======
    final factsOpen = widget.memory.overview.contains('facts');
    final notesOpen = widget.memory.overview.contains('notes');
    final duration = AppMotion.of(context, AppMotion.standard);

    // One kind of fact: the first with its label, the rest under it once open.
    List<Widget> facts<T>({
      required List<T> items,
      required Widget glyph,
      required String label,
      Color? color,
      required String Function(T) text,
      String Function(T)? extra,
      ValueChanged<T>? onTap,
    }) => [
      for (final (i, item) in (factsOpen ? items : items.take(1)).indexed)
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
          child: _Fact(
            glyph: i == 0 ? glyph : const SizedBox.shrink(),
            label: i == 0 ? label : '',
            labelColor: color,
            text: text(item),
            full: factsOpen,
            extra: [
              ?extra?.call(item),
              if (!factsOpen && items.length > 1) '+${items.length - 1}',
            ].where((s) => s.isNotEmpty).join('  '),
            onTap: factsOpen && onTap != null ? () => onTap(item) : null,
          ),
        ),
    ];

    final factGroups = [
      if (working.isNotEmpty)
        facts(
          items: working,
          glyph: const _Pulse(size: 8),
          label: l10n.chatTimelineNow,
          text: (t) => t.title,
          extra: (t) => t.total > 1 ? '${_count(t.done)}/${_count(t.total)}' : '',
          onTap: widget.onTask,
        ),
      if (blocked.isNotEmpty)
        facts(
          items: blocked,
          glyph: Icon(AppIcons.error, size: 12, color: dsh.warning),
          label: l10n.chatTimelineBlocked,
          color: dsh.warning,
          text: (t) => t.note.isEmpty ? t.title : '${t.title} · ${t.note}',
          onTap: widget.onTask,
        ),
      if (asks.isNotEmpty)
        facts(
          items: asks,
          glyph: Icon(AppIcons.info, size: 12, color: colors.primary),
          label: l10n.chatTimelineAsk,
          color: colors.primary,
          text: (s) => s,
        ),
    ];
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.45), width: 0.6),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // The glow behind the ring: one soft wash of the accent, no more.
            Positioned(
              left: -60,
              top: -70,
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: AppMotion.of(context, AppMotion.slow),
                  width: 230,
                  height: 230,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [accent.withValues(alpha: 0.14), accent.withValues(alpha: 0)]),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      TimelineRing(
                        parts: parts,
                        size: 72,
                        stroke: 6,
                        reveal: true,
                        child: TimelinePercent(
                          progress: progress,
                          signScale: 0.55,
                          style: AppType.tabular(
                            theme.textTheme.titleLarge!.copyWith(
                              fontWeight: FontWeight.w600,
                              color: finished ? dsh.success : colors.onSurface,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    tree.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium!.copyWith(
                                      fontWeight: FontWeight.w600,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
<<<<<<< HEAD
                                if (onActions != null)
=======
                                if (widget.onActions case final onActions?)
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
                                  SizedBox.square(
                                    dimension: 28,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      iconSize: 18,
                                      tooltip: l10n.chatTimelineActions,
                                      onPressed: onActions,
                                      icon: Icon(AppIcons.more, color: dsh.textTertiary),
                                    ),
                                  ),
                              ],
                            ),
                            if (tree.description.isNotEmpty) ...[
                              const SizedBox(height: 3),
<<<<<<< HEAD
                              Text(
                                tree.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall!.copyWith(color: dsh.textTertiary, height: 1.4),
=======
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _toggle('description'),
                                child: SmoothSize(
                                  duration: duration,
                                  curve: AppMotion.glide,
                                  alignment: Alignment.topLeft,
                                  child: Text(
                                    tree.description,
                                    maxLines: widget.memory.overview.contains('description') ? null : 2,
                                    overflow: TextOverflow.fade,
                                    style: theme.textTheme.bodySmall!.copyWith(color: dsh.textTertiary, height: 1.4),
                                  ),
                                ),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              [
                                l10n.chatTimelineTaskCount(total),
                                if (updated.isNotEmpty) l10n.chatTimelineUpdated(updated),
                              ].join(' · '),
                              style: AppType.tabular(small),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TimelineSegments(parts: parts, height: 6, breathe: true),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    children: [
                      for (final part in timelineSegments)
                        if ((m?.leaves[part] ?? 0) > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2),
                                  color: timelinePartColor(context, part, finished: finished),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(labels[part]!, style: small),
                              const SizedBox(width: 3),
                              Text(
                                '${m!.leaves[part]}',
                                style: AppType.tabular(
                                  small.copyWith(color: colors.onSurfaceVariant, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                    ],
                  ),
<<<<<<< HEAD
                  if (working.isNotEmpty || blocked.isNotEmpty || asks.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Divider(height: 1, thickness: 0.6, color: colors.outlineVariant.withValues(alpha: 0.5)),
                    const SizedBox(height: 10),
                    if (working.isNotEmpty)
                      _Fact(
                        glyph: const _Pulse(size: 8),
                        label: l10n.chatTimelineNow,
                        text: working.first.title,
                        extra: [
                          if (working.first.total > 1) '${_count(working.first.done)}/${_count(working.first.total)}',
                          if (working.length > 1) '+${working.length - 1}',
                        ].join('  '),
                      ),
                    if (working.isNotEmpty && blocked.isNotEmpty) const SizedBox(height: 6),
                    if (blocked.isNotEmpty)
                      _Fact(
                        glyph: Icon(AppIcons.error, size: 12, color: dsh.warning),
                        label: l10n.chatTimelineBlocked,
                        labelColor: dsh.warning,
                        text: blocked.first.note.isEmpty
                            ? blocked.first.title
                            : '${blocked.first.title} · ${blocked.first.note}',
                        extra: blocked.length > 1 ? '+${blocked.length - 1}' : '',
                      ),
                    if (asks.isNotEmpty && (working.isNotEmpty || blocked.isNotEmpty)) const SizedBox(height: 6),
                    if (asks.isNotEmpty)
                      _Fact(
                        glyph: Icon(AppIcons.info, size: 12, color: colors.primary),
                        label: l10n.chatTimelineAsk,
                        labelColor: colors.primary,
                        text: asks.first,
                        extra: asks.length > 1 ? '+${asks.length - 1}' : '',
                      ),
=======
                  if (factGroups.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Divider(height: 1, thickness: 0.6, color: colors.outlineVariant.withValues(alpha: 0.5)),
                    const SizedBox(height: 10),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _toggle('facts'),
                      child: SmoothSize(
                        duration: duration,
                        curve: AppMotion.glide,
                        alignment: Alignment.topCenter,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (i, group) in factGroups.indexed) ...[
                              if (i > 0) const SizedBox(height: 6),
                              ...group,
                            ],
                          ],
                        ),
                      ),
                    ),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
                  ],
                  // The latest notes on the plan, newest last, as in a conversation.
                  if (notes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Divider(height: 1, thickness: 0.6, color: colors.outlineVariant.withValues(alpha: 0.5)),
                    const SizedBox(height: 10),
<<<<<<< HEAD
                    for (final note in notes.skip(notes.length > 2 ? notes.length - 2 : 0))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _Thread(note: note),
=======
                    SmoothSize(
                      duration: duration,
                      curve: AppMotion.glide,
                      alignment: Alignment.topCenter,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final note in notesOpen ? notes : notes.skip(notes.length > 2 ? notes.length - 2 : 0))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _Thread(note: note),
                            ),
                        ],
                      ),
                    ),
                    if (notes.length > 2)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: _MoreToggle(
                          open: notesOpen,
                          label: notesOpen ? l10n.chatTimelineShowLess : l10n.chatTimelineAllNotes(notes.length),
                          onTap: () => _toggle('notes'),
                        ),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

<<<<<<< HEAD
/// 「● 正在做  错误码映射        2/5」 in the overview.
class _Fact extends StatelessWidget {
  const _Fact({required this.glyph, required this.label, required this.text, this.extra = '', this.labelColor});
=======
/// 「● 正在做  错误码映射        2/5」 in the overview: one line, or the whole
/// text when the facts are open.
class _Fact extends StatelessWidget {
  const _Fact({
    required this.glyph,
    required this.label,
    required this.text,
    this.extra = '',
    this.labelColor,
    this.full = false,
    this.onTap,
  });
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d

  final Widget glyph;
  final String label;
  final String text;
  final String extra;
  final Color? labelColor;
<<<<<<< HEAD
=======
  final bool full;

  /// Opens what the fact is about.
  final VoidCallback? onTap;
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dsh = DshColors.of(context);
<<<<<<< HEAD
    return Row(
      children: [
        SizedBox(width: 14, child: Center(child: glyph)),
=======
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 14, height: 18, child: Center(child: glyph)),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
        const SizedBox(width: 6),
        SizedBox(
          width: 52,
          child: Text(
            label,
            style: theme.textTheme.labelSmall!.copyWith(
              color: labelColor ?? dsh.textTertiary,
              fontWeight: FontWeight.w600,
<<<<<<< HEAD
=======
              height: 1.6,
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
            ),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.standard),
            layoutBuilder: (current, previous) =>
<<<<<<< HEAD
                Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
            child: Text(
              text,
              key: ValueKey(text),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall!.copyWith(color: theme.colorScheme.onSurface),
=======
                Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
            child: Text(
              text,
              key: ValueKey(text),
              maxLines: full ? null : 1,
              overflow: full ? null : TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall!.copyWith(color: theme.colorScheme.onSurface, height: 1.45),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
            ),
          ),
        ),
        if (extra.isNotEmpty) ...[
          const SizedBox(width: 8),
<<<<<<< HEAD
          Text(extra, style: AppType.tabular(theme.textTheme.labelSmall!.copyWith(color: dsh.textTertiary))),
        ],
      ],
    );
=======
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(extra, style: AppType.tabular(theme.textTheme.labelSmall!.copyWith(color: dsh.textTertiary))),
          ),
        ],
        if (onTap != null) ...[
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(AppIcons.disclosure, size: 11, color: dsh.textTertiary),
          ),
        ],
      ],
    );
    final tap = onTap;
    return tap == null ? row : GestureDetector(behavior: HitTestBehavior.opaque, onTap: tap, child: row);
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    super.key,
    required this.line,
    required this.measure,
    required this.share,
    required this.current,
    required this.open,
    required this.notes,
    required this.onTap,
<<<<<<< HEAD
=======
    required this.onOpen,
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
    this.onAct,
  });

  final _Line line;
  final TimelineMeasure? measure;

  /// Its part of the parent's weight, 0–1.
  final double share;

  /// The task being worked on right now.
  final bool current;

  /// A group unfolded, or a leaf's details shown.
  final bool open;

  /// Notes left on this task, oldest first.
  final List<TimelineAnnotation> notes;
  final VoidCallback onTap;

<<<<<<< HEAD
  /// Opens the task's actions ([choice] null) or takes one; null where the
  /// Timeline cannot be changed.
=======
  /// Opens the task's own page (a long press, or 「详情」).
  final VoidCallback onOpen;

  /// Takes one of the task's actions; null where the Timeline cannot be changed.
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
  final void Function([_Choice? choice])? onAct;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dsh = DshColors.of(context);
    final task = line.task;
    final group = line.group;
    final status = measure?.status ?? task.status;
    final finished = status == 'done';
    final progress = measure?.progress ?? 0;
    final small = theme.textTheme.bodySmall!.copyWith(color: dsh.textTertiary, height: 1.45);
    final tiny = AppType.tabular(theme.textTheme.labelSmall!.copyWith(color: dsh.textTertiary));
    final extra = [
      if (task.description.isNotEmpty && !group) task.description,
      if (task.note.isNotEmpty && status != 'blocked') task.note,
      if (task.details.isNotEmpty) task.details,
    ];
    final meta = [
      if (share > 0 && share < 1) l10n.chatTimelineShare('${(share * 100).round()}%'),
      if (task.updatedAt > 0) l10n.chatTimelineUpdated(_ago(task.updatedAt)),
    ].join(' · ');
<<<<<<< HEAD
    final tappable = group || extra.isNotEmpty || meta.isNotEmpty || notes.isNotEmpty || onAct != null;
=======
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
    // The caret marks what folds or has more to read; the time, share and buttons alone show on a tap.
    final caret = group || extra.isNotEmpty || notes.isNotEmpty;
    final act = onAct;
    final duration = AppMotion.of(context, AppMotion.standard);
    return CustomPaint(
      painter: _Connectors(
        depth: line.depth,
        trail: line.trail,
        last: line.last,
        trunk: group && open,
        color: colors.outlineVariant.withValues(alpha: 0.7),
      ),
      child: Padding(
        padding: EdgeInsets.only(left: line.depth * _indent),
        child: InkWell(
<<<<<<< HEAD
          onTap: tappable ? onTap : null,
          onLongPress: act == null ? null : () => act(),
=======
          onTap: onTap,
          onLongPress: () {
            Feel.tick();
            onOpen();
          },
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: duration,
            curve: AppMotion.std,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: current ? 0.07 : 0),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.fromLTRB(4, 9, 8, 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 18,
                  height: 20,
                  child: Center(
                    child: _StatusGlyph(status: status, progress: progress, current: current),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AnimatedDefaultTextStyle(
                              duration: duration,
                              style: theme.textTheme.bodyMedium!.copyWith(
                                color: finished ? dsh.textTertiary : colors.onSurface,
                                fontWeight: current || group ? FontWeight.w600 : FontWeight.w400,
                                height: 1.35,
                              ),
<<<<<<< HEAD
                              child: Text(task.title, maxLines: 2, overflow: TextOverflow.ellipsis),
=======
                              child: Text(task.title, maxLines: open ? 4 : 2, overflow: TextOverflow.ellipsis),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
                            ),
                          ),
                          if (notes.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(AppIcons.chat, size: 12, color: dsh.textTertiary),
                                  const SizedBox(width: 2),
                                  Text('${notes.length}', style: tiny),
                                ],
                              ),
                            ),
                          ],
                          if (task.priority case final priority?) ...[
                            const SizedBox(width: 6),
                            Padding(
                              padding: const EdgeInsets.only(top: 1),
                              child: AnimatedSwitcher(
                                duration: duration,
                                transitionBuilder: (child, animation) =>
                                    ScaleTransition(scale: animation, child: child),
                                child: _PriorityTag(priority, key: ValueKey(priority)),
                              ),
                            ),
                          ],
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: group
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (!finished) ...[
                                        TimelineSegments(parts: measure?.parts ?? const {}, width: 34, height: 4),
                                        const SizedBox(width: 6),
                                      ],
                                      if (!finished) TimelinePercent(progress: progress, style: tiny),
                                    ],
                                  )
                                : task.total > 1 && !finished
                                ? Text('${_count(task.done)}/${_count(task.total)}', style: tiny)
                                : const SizedBox.shrink(),
                          ),
                          if (caret) ...[
                            const SizedBox(width: 4),
                            AnimatedRotation(
                              turns: open ? 0.5 : 0,
                              duration: duration,
                              curve: AppMotion.glide,
                              child: Icon(AppIcons.expand, size: 12, color: dsh.textTertiary.withValues(alpha: 0.75)),
                            ),
                          ],
                        ],
                      ),
                      if (group && task.description.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
<<<<<<< HEAD
                          child: Text(task.description, maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
=======
                          child: SmoothSize(
                            duration: duration,
                            curve: AppMotion.glide,
                            alignment: Alignment.topLeft,
                            child: Text(
                              task.description,
                              maxLines: open ? 4 : 1,
                              overflow: TextOverflow.ellipsis,
                              style: small,
                            ),
                          ),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
                        ),
                      if (status == 'blocked' && task.note.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(l10n.chatTimelineBlockedBy(task.note), style: small.copyWith(color: dsh.warning)),
                        ),
<<<<<<< HEAD
=======
                      // A group's discussion is read on its own page.
                      if (group && open && notes.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: _MoreToggle(
                            open: false,
                            forward: true,
                            label: l10n.chatTimelineAllNotes(notes.length),
                            onTap: onOpen,
                          ),
                        ),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
                      if (!group)
                        ExpandReveal(
                          open: open,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 6,
                              children: [
                                for (final text in extra) SelectableText(text, style: small),
                                if (meta.isNotEmpty) Text(meta, style: tiny),
                                for (final note in notes) _Thread(note: note),
<<<<<<< HEAD
                                if (act != null && !finished)
                                  Wrap(
                                    spacing: 6,
                                    children: [
=======
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    _ActionChip(
                                      icon: AppIcons.info,
                                      label: l10n.chatTimelineOpenDetails,
                                      onTap: onOpen,
                                    ),
                                    if (act != null && !finished) ...[
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
                                      _ActionChip(
                                        icon: status == 'paused' ? AppIcons.play : AppIcons.pause,
                                        label: status == 'paused' ? l10n.chatTimelineResume : l10n.chatTimelinePause,
                                        onTap: () => act(
                                          _Control(status == 'paused' ? TimelineIntent.resume : TimelineIntent.pause),
                                        ),
                                      ),
                                      _ActionChip(
                                        icon: AppIcons.chat,
                                        label: l10n.chatTimelineDiscuss,
                                        onTap: () => act(const _Note()),
                                      ),
                                      _ActionChip(icon: AppIcons.more, label: l10n.chatTimelinePriority, onTap: act),
                                    ],
<<<<<<< HEAD
                                  ),
=======
                                  ],
                                ),
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The task's state as a glyph that turns over when it changes (a finished
/// one pops in). Work in progress, a task or a whole group, is a thin ring
/// that fills; the task being worked on sends out a slow ripple.
class _StatusGlyph extends StatelessWidget {
<<<<<<< HEAD
  const _StatusGlyph({required this.status, required this.progress, required this.current});
=======
  const _StatusGlyph({required this.status, required this.progress, this.current = false});
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d

  final String status;
  final double progress;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dsh = DshColors.of(context);
    final Widget glyph = switch (status) {
      'done' => Icon(AppIcons.done, size: 15, color: dsh.success),
      'active' => Stack(
        alignment: Alignment.center,
        children: [
          if (current) const _Pulse(size: 14, ripple: true),
          TweenAnimationBuilder<double>(
            tween: Tween(end: progress),
            duration: AppMotion.of(context, AppMotion.emphasized),
            curve: AppMotion.glide,
            builder: (context, value, _) => CustomPaint(
              size: const Size.square(14),
              painter: _Ring(value: value, color: colors.primary),
            ),
          ),
        ],
      ),
      'paused' => Icon(AppIcons.paused, size: 15, color: dsh.textTertiary),
      'blocked' => Icon(AppIcons.error, size: 15, color: dsh.warning),
      _ => CustomPaint(
        size: const Size.square(14),
        painter: _Ring(value: 0, color: dsh.textTertiary.withValues(alpha: 0.8)),
      ),
    };
    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.emphasized),
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: Tween(begin: 0.3, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack)),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: KeyedSubtree(key: ValueKey(status), child: glyph),
    );
  }
}

/// A primary dot that breathes, or (as [ripple]) a ring that spreads and
/// fades behind a glyph. Still when animations are off.
class _Pulse extends StatefulWidget {
<<<<<<< HEAD
  const _Pulse({required this.size, this.ripple = false});
=======
  const _Pulse({required this.size, this.ripple = false, this.color});
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d

  final double size;
  final bool ripple;

<<<<<<< HEAD
=======
  /// The primary colour by default.
  final Color? color;

>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: AppMotion.breath);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _t.stop();
    } else if (!_t.isAnimating) {
      widget.ripple ? _t.repeat() : _t.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    final primary = Theme.of(context).colorScheme.primary;
=======
    final primary = widget.color ?? Theme.of(context).colorScheme.primary;
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
    return AnimatedBuilder(
      animation: _t,
      builder: (context, _) {
        final t = Curves.easeOut.transform(_t.value);
        if (widget.ripple) {
          return Transform.scale(
            scale: 1 + 0.9 * t,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primary.withValues(alpha: 0.22 * (1 - t)),
              ),
            ),
          );
        }
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: primary,
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: 0.18 + 0.3 * t),
                blurRadius: 2 + 5 * t,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A hairline track with a round-capped arc from twelve o'clock.
class _Ring extends CustomPainter {
  const _Ring({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 1.6;
    const turn = 6.283185307179586;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(rect, paint..color = color.withValues(alpha: value > 0 ? 0.22 : color.a));
    if (value <= 0) return;
    // A sliver is still a visible start.
    canvas.drawArc(rect, -turn / 4, value.clamp(0.06, 1.0) * turn, false, paint..color = color);
  }

  @override
  bool shouldRepaint(_Ring old) => old.value != value || old.color != color;
}

class _PriorityTag extends StatelessWidget {
  const _PriorityTag(this.priority, {super.key});

  final String priority;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dsh = DshColors.of(context);
    final urgent = priority == 'P0';
    final color = urgent ? dsh.warning : dsh.textTertiary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: urgent ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        priority,
        style: theme.textTheme.labelSmall!.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// The tree's lines: a rounded elbow into each row from its parent's trunk,
/// the trunk carrying on past rows that have later siblings, the trunks of
/// higher levels passing by, and a new trunk dropping from an open group.
class _Connectors extends CustomPainter {
  const _Connectors({
    required this.depth,
    required this.trail,
    required this.last,
    required this.trunk,
    required this.color,
  });

  final int depth;
  final List<bool> trail;
  final bool last;
  final bool trunk;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    double x(int level) => level * _indent + _glyphX;
    // Higher trunks run straight through while their branch has more to come.
    for (var level = 0; level < depth - 1; level++) {
      if (trail[level + 1]) canvas.drawLine(Offset(x(level), 0), Offset(x(level), size.height), paint);
    }
    if (depth > 0) {
      const r = 6.0;
      final trunkX = x(depth - 1);
      final end = depth * _indent + 4 - 1;
      canvas.drawPath(
        Path()
          ..moveTo(trunkX, 0)
          ..lineTo(trunkX, _glyphY - r)
          ..quadraticBezierTo(trunkX, _glyphY, trunkX + r, _glyphY)
          ..lineTo(end, _glyphY),
        paint,
      );
      if (!last) canvas.drawLine(Offset(trunkX, _glyphY - r), Offset(trunkX, size.height), paint);
    }
    if (trunk) {
      final own = x(depth);
      canvas.drawLine(Offset(own, _glyphY + 10), Offset(own, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_Connectors old) =>
      old.depth != depth || old.last != last || old.trunk != trunk || old.color != color || old.trail != trail;
}

// ── Changing the plan ────────────────────────────────────────────────────────

sealed class _Choice {
  const _Choice();
}

final class _Control extends _Choice {
  const _Control(this.intent);

  final TimelineIntent intent;
}

final class _Note extends _Choice {
  const _Note();
}

final class _Priority extends _Choice {
  const _Priority(this.priority);

  final TimelinePriority? priority;
}

<<<<<<< HEAD
=======
String _said(L10n l10n, TimelineSent sent, String ok) => switch (sent) {
  TimelineSent.sent => ok,
  TimelineSent.savedOnly => l10n.chatTimelineSavedOnly,
  TimelineSent.unavailable => l10n.chatTimelineUnavailable,
};

/// Pause or resume, a note, or a priority for the plan ([task] null) or a
/// task: [choice] when a button named it, else picked from a sheet.
Future<void> _act(
  BuildContext context,
  WidgetRef ref,
  String sessionId,
  TimelineTree tree,
  TimelineTask? task,
  String status, [
  _Choice? choice,
]) async {
  Feel.tick();
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  choice ??= await showAppSheet<_Choice>(
    context,
    builder: (_) => _ActionsSheet(tree: tree, task: task, status: status),
  );
  if (choice == null || !context.mounted) return;
  final editor = TimelineEditor(ref, sessionId);
  try {
    switch (choice) {
      case _Control(:final intent):
        final sent = await editor.control(tree, task, intent);
        messenger?.showBriefNotice(_said(l10n, sent, l10n.chatTimelineAsked));
      case _Note():
        final text = await showAppSheet<String>(
          context,
          isScrollControlled: true,
          builder: (_) => _NoteComposer(about: task?.title ?? tree.title),
        );
        if (text == null || !context.mounted) return;
        final sent = await editor.note(tree, task, text);
        messenger?.showBriefNotice(_said(l10n, sent, l10n.chatTimelineNoted));
      case _Priority(:final priority):
        if (await editor.priority(tree, task!, priority) == null) {
          messenger?.showBriefNotice(l10n.chatTimelineUnavailable);
        }
    }
  } catch (_) {
    messenger?.showBriefNotice(l10n.chatTimelineEditFailed);
  }
}

/// A note on a report, for the agent to read and answer.
Future<void> _noteOnReport(BuildContext context, WidgetRef ref, String sessionId, TimelineReport report) async {
  Feel.tick();
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final text = await showAppSheet<String>(
    context,
    isScrollControlled: true,
    builder: (_) => _NoteComposer(about: _reportName(l10n, report)),
  );
  if (text == null || !context.mounted) return;
  try {
    final sent = await TimelineEditor(ref, sessionId).noteReport(report, text);
    messenger?.showBriefNotice(_said(l10n, sent, l10n.chatTimelineNoted));
  } catch (_) {
    messenger?.showBriefNotice(l10n.chatTimelineEditFailed);
  }
}

>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
/// What can be done to the plan or a task: pause or pick up again, leave a
/// note, and for a task its priority (applied on the tap).
class _ActionsSheet extends StatelessWidget {
  const _ActionsSheet({required this.tree, required this.task, required this.status});

  final TimelineTree tree;
  final TimelineTask? task;
  final String status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final dsh = DshColors.of(context);
    final task = this.task;
    final paused = status == 'paused';
    final current = task?.priority;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetTitleBar(task?.title ?? tree.title),
          Padding(
            padding: const EdgeInsets.fromLTRB(_inset, 0, _inset, 12),
            child: Text(
              '${task == null ? l10n.chatTimelineMsgPlan : l10n.chatTimelineMsgTask} · ${timelineStatusLabel(l10n, status)}',
              style: theme.textTheme.bodySmall!.copyWith(color: dsh.textTertiary),
            ),
          ),
          SheetGroup(
            children: [
              if (status != 'done')
                ListPageRow(
                  icon: paused ? AppIcons.play : AppIcons.pause,
                  title: switch ((paused, task == null)) {
                    (true, true) => l10n.chatTimelineResumePlan,
                    (true, false) => l10n.chatTimelineResume,
                    (false, true) => l10n.chatTimelinePausePlan,
                    (false, false) => l10n.chatTimelinePause,
                  },
                  subtitle: paused ? l10n.chatTimelineResumeHint : l10n.chatTimelinePauseHint,
                  subtitleMaxLines: 2,
                  chevron: false,
                  onTap: () => Navigator.pop(context, _Control(paused ? TimelineIntent.resume : TimelineIntent.pause)),
                ),
              ListPageRow(
                icon: AppIcons.chat,
                title: l10n.chatTimelineDiscuss,
                subtitle: l10n.chatTimelineDiscussHint,
                subtitleMaxLines: 2,
                chevron: false,
                onTap: () => Navigator.pop(context, const _Note()),
              ),
            ],
          ),
          if (task != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(_inset, 12, _inset, 16),
              child: Row(
                children: [
                  Text(l10n.chatTimelinePriority, style: theme.textTheme.bodyMedium),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SegmentedPill<String>(
                      segments: [
                        PillSegment('', l10n.chatTimelinePriorityNone),
                        for (final p in TimelinePriority.values) PillSegment(p.wire, p.wire),
                      ],
                      selected: current ?? '',
                      onChanged: (wire) {
                        if (wire == (current ?? '')) return;
                        Feel.tick();
                        Navigator.pop(
                          context,
                          _Priority(TimelinePriority.values.where((p) => p.wire == wire).firstOrNull),
                        );
                      },
                    ),
                  ),
                ],
              ),
            )
          else
            const SizedBox(height: 12),
        ],
      ),
    );
  }
}

<<<<<<< HEAD
/// A note to the agent about the plan or a task: a roomy field and a send
/// button that wakes when there is something to send.
=======
/// A note to the agent about the plan, a task or a report: a roomy field and
/// a send button that wakes when there is something to send.
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
class _NoteComposer extends StatefulWidget {
  const _NoteComposer({required this.about});

  final String about;

  @override
  State<_NoteComposer> createState() => _NoteComposerState();
}

class _NoteComposerState extends State<_NoteComposer> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send() {
    final text = _text.text.trim();
    if (text.isNotEmpty) Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dsh = DshColors.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetTitleBar(l10n.chatTimelineDiscuss),
            Padding(
              padding: const EdgeInsets.fromLTRB(_inset, 0, _inset, 10),
              child: Text(
                l10n.chatTimelineAbout(widget.about),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall!.copyWith(color: dsh.textTertiary),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _inset),
              child: TextField(
                controller: _text,
                autofocus: true,
                minLines: 3,
                maxLines: 8,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: l10n.chatTimelineNoteHint,
                  filled: true,
                  fillColor: colors.onSurface.withValues(alpha: 0.04),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(_inset, 12, _inset, 16),
              child: ValueListenableBuilder(
                valueListenable: _text,
                builder: (context, value, _) => FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                  onPressed: value.text.trim().isEmpty ? null : _send,
                  icon: const Icon(AppIcons.send, size: 18),
                  label: Text(l10n.chatTimelineNoteSend),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 「⏸ 暂停」: a small tonal capsule under an open task.
class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: colors.primary.withValues(alpha: 0.08),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 5, 11, 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: colors.primary),
              const SizedBox(width: 4),
              Text(label, style: theme.textTheme.labelMedium!.copyWith(color: colors.primary)),
            ],
          ),
        ),
      ),
    );
  }
}

<<<<<<< HEAD
=======
/// 「› 展开其余 3 项」 / 「⌄ 收起」: a quiet text toggle in the primary colour.
/// [forward] makes it a link to another page instead.
class _MoreToggle extends StatelessWidget {
  const _MoreToggle({required this.open, required this.label, required this.onTap, this.forward = false});

  final bool open;
  final String label;
  final VoidCallback onTap;
  final bool forward;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedRotation(
              turns: forward ? 0 : (open ? 0.25 : 0),
              duration: AppMotion.of(context, AppMotion.standard),
              curve: AppMotion.glide,
              child: Icon(AppIcons.disclosure, size: 12, color: color),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: AnimatedSwitcher(
                duration: AppMotion.of(context, AppMotion.quick),
                layoutBuilder: (current, previous) =>
                    Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
                child: Text(
                  label,
                  key: ValueKey(label),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium!.copyWith(color: color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small tinted word: 「已回复」, 「进行中」.
class _Badge extends StatelessWidget {
  const _Badge(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: AppMotion.of(context, AppMotion.standard),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
    child: Text(
      text,
      maxLines: 1,
      style: Theme.of(context).textTheme.labelSmall!.copyWith(color: color, fontWeight: FontWeight.w600),
    ),
  );
}

>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
/// One note and what came of it: who and when, the text, a receipt for a
/// pause or resume, and the agent's reply under a small hook.
class _Thread extends StatelessWidget {
  const _Thread({required this.note});

  final TimelineAnnotation note;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dsh = DshColors.of(context);
    final tiny = AppType.tabular(theme.textTheme.labelSmall!.copyWith(color: dsh.textTertiary));
    final body = theme.textTheme.bodySmall!.copyWith(color: colors.onSurface, height: 1.45);
    final reply = note.reply;
    return Container(
      padding: const EdgeInsets.only(left: 10),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: colors.primary.withValues(alpha: 0.35), width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(l10n.chatTimelineYou, style: tiny.copyWith(fontWeight: FontWeight.w600)),
              Text(' · ${forumAgo(note.createdAt)}', style: tiny),
              const Spacer(),
              if (note.control case final control?) _Receipt(control: control),
            ],
          ),
          const SizedBox(height: 2),
          SelectableText(note.text, style: body),
          if (reply != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Transform.flip(flipX: true, child: Icon(AppIcons.reply, size: 12, color: dsh.textTertiary)),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: SelectableText(reply.text, style: body.copyWith(color: dsh.textTertiary)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Where a pause or resume request stands: sent and waiting, maybe lost, or
/// what the agent did with it.
class _Receipt extends StatelessWidget {
  const _Receipt({required this.control});

  final TimelineControlReceipt control;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dsh = DshColors.of(context);
    final colors = Theme.of(context).colorScheme;
    final action = control.action == 'resume' ? l10n.chatTimelineResume : l10n.chatTimelinePause;
    final (state, color) = switch (control.outcome?.status) {
      'applied' => (l10n.chatTimelineOutcomeApplied, dsh.success),
      'completed' => (l10n.chatTimelineOutcomeCompleted, dsh.success),
      'answered' => (l10n.chatTimelineOutcomeAnswered, dsh.success),
      'unavailable' => (l10n.chatTimelineOutcomeUnavailable, dsh.warning),
      'superseded' => (l10n.chatTimelineOutcomeSuperseded, dsh.textTertiary),
      _ => switch (control.delivery) {
        'unknown' => (l10n.chatTimelineReceiptUnknown, dsh.warning),
        'sending' => (l10n.chatTimelineReceiptSending, colors.primary),
        _ => (l10n.chatTimelineReceiptWaiting, colors.primary),
      },
    };
<<<<<<< HEAD
    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.standard),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
      child: Text(
        '$action · $state',
        style: Theme.of(context).textTheme.labelSmall!.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// ── Reports ──────────────────────────────────────────────────────────────────

class _Reports extends StatelessWidget {
  const _Reports({super.key, required this.reports});

  /// Newest first.
  final List<TimelineReport> reports;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(_inset, 8, _inset, 40),
      children: [
        for (final (i, r) in reports.indexed)
          FadeSlideIn(
            key: ValueKey(r.id),
            index: i,
            child: _ReportEntry(report: r, first: i == 0, last: i == reports.length - 1),
          ),
      ],
    );
  }
}

/// One report on the rail: a dot (filled and haloed for the latest), the
/// period it covers, then what moved, what is unsure and what needs you.
class _ReportEntry extends StatelessWidget {
  const _ReportEntry({required this.report, required this.first, required this.last});

  final TimelineReport report;
  final bool first;
  final bool last;

  static const _rail = 22.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dsh = DshColors.of(context);
    final small = theme.textTheme.labelSmall!.copyWith(color: dsh.textTertiary);
    final body = theme.textTheme.bodyMedium!.copyWith(height: 1.5);
    final start = DateTime.fromMillisecondsSinceEpoch(report.start);
    final end = DateTime.fromMillisecondsSinceEpoch(report.end);
    final sameDay = start.year == end.year && start.month == end.month && start.day == end.day;
    final clock = DateFormat.Hm(l10n.localeName);
    final day = DateFormat.Md(l10n.localeName);
    final when = sameDay
        ? '${day.format(start)} ${clock.format(start)} – ${clock.format(end)}'
        : '${day.format(start)} ${clock.format(start)} – ${day.format(end)} ${clock.format(end)}';
    final minutes = ((report.end - report.start) / 60000).round();
    final period = minutes >= 60 && minutes % 60 == 0
        ? l10n.chatTimelineReportHours(minutes ~/ 60)
        : l10n.chatTimelineReportMinutes(minutes);
    final line = colors.outlineVariant.withValues(alpha: 0.6);
    // Summaries of longer periods carry a larger dot.
    final dot = report.level > 0 ? 11.0 : 9.0;

    Widget lines(List<String> items, Color mark) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        for (final text in items)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 9, right: 10),
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: mark),
                ),
              ),
              Expanded(child: SelectableText(text, style: body)),
            ],
          ),
      ],
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: _rail,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                // The rail runs through the dots and stops at the oldest.
                Positioned(
                  top: first ? 7 : 0,
                  bottom: last ? null : 0,
                  height: last ? 7 : null,
                  child: Container(width: 1, color: line),
                ),
                if (first) const Positioned(top: 0, child: _Pulse(size: 14, ripple: true)),
                Positioned(
                  top: 7 - dot / 2,
                  child: Container(
                    width: dot,
                    height: dot,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: first ? colors.primary : theme.scaffoldBackgroundColor,
                      border: Border.all(color: first ? colors.primary : line, width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        period,
                        style: small.copyWith(
                          color: first ? colors.primary : dsh.textTertiary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(when, style: AppType.tabular(small))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  lines(report.progress, colors.onSurfaceVariant.withValues(alpha: 0.45)),
                  if (report.uncertainties.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(l10n.chatTimelineUncertain, style: small),
                    const SizedBox(height: 4),
                    lines(report.uncertainties, dsh.textTertiary),
                  ],
                  if (report.userActions.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                      decoration: BoxDecoration(
                        color: dsh.warningContainer.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: dsh.warning.withValues(alpha: 0.2), width: 0.6),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.chatTimelineForYou,
                            style: small.copyWith(color: dsh.warning, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          lines(report.userActions, dsh.warning),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
=======
    return _Badge('$action · $state', color: color);
>>>>>>> 3282a5f73473d4278695d6ddf6e58e1f153b073d
  }
}

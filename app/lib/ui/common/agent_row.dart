// Agent avatar and one agent's row, shared by the conversation lanes.

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../common/list_page_row.dart';
import '../common/overview_card.dart' show OverviewChevron;
import '../common/status_chip.dart';
import '../fx/bot_avatar/bot_avatar.dart' as fx;
import '../theme/theme.dart';

/// 智能体的头像:按名字固定一只 Libraries.dev 小机器人(形状、颜色跟主题色),
/// 运行中会跳动干活,其余时候是一帧静止画面。「+3」这种余数仍是一个圆里写字。
class AgentAvatar extends StatelessWidget {
  const AgentAvatar(this.name, {super.key, this.size = 28, this.ring, this.working = false});

  final String name;
  final double size;

  /// A ring in the surface colour (overlapping avatars in a stack): the bot
  /// then sits on a disc of it, so the stack still reads as separate faces.
  final Color? ring;

  /// The agent is running: the bot hops while it works.
  final bool working;

  static String letterOf(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final disc = ring;
    if (name.startsWith('+')) return _LetterAvatar(name, size: size, ring: disc);
    final bot = fx.BotAvatar(
      id: name.trim(),
      size: disc == null ? size : size * 0.82,
      state: working ? fx.BotAvatarState.working : fx.BotAvatarState.idle,
      // Glossy plastic: drawn on the first frame; plush fur bakes in the background.
      shading: fx.BotAvatarShading.plastic,
      excludeFromSemantics: true,
    );
    if (disc == null) return bot;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: ShapeDecoration(color: disc, shape: const CircleBorder()),
      child: bot,
    );
  }
}

/// 余数「+3」:中性色圆 + 字。
class _LetterAvatar extends StatelessWidget {
  const _LetterAvatar(this.text, {required this.size, this.ring});

  final String text;
  final double size;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final fill = dark
        ? Color.alphaBlend(Colors.white.withValues(alpha: 0.12), theme.colorScheme.surface)
        : Color.alphaBlend(theme.colorScheme.onSurface.withValues(alpha: 0.07), theme.colorScheme.surface);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: fill,
          shape: CircleBorder(side: ring == null ? BorderSide.none : BorderSide(color: ring!, width: 2)),
        ),
        child: Text(
          text,
          textScaler: TextScaler.noScaling,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: size * 0.42,
            height: 1,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// 一个智能体的一行(谱系和团队成员共用):左头像、标题(可带小标签)、
/// 副标题,右边状态胶囊和 ›;不能点的行在 › 的位置留白,胶囊仍在一列。
class AgentRow extends StatelessWidget {
  const AgentRow({
    super.key,
    required this.name,
    required this.title,
    required this.subtitle,
    required this.tone,
    required this.stateLabel,
    this.badge,
    this.depth = 0,
    this.onTap,
  });

  /// Whose initial the avatar shows.
  final String name;
  final String title;
  final Widget subtitle;
  final StatusTone tone;
  final String stateLabel;

  /// Small widget right after the title (「当前」).
  final Widget? badge;

  /// Tree level: each one indents by [indent].
  final int depth;
  final VoidCallback? onTap;

  /// Indent per level: the avatar column of the level above.
  static const indent = 20.0;

  /// The › column (4 + glyph 20, as in [ListPageRow]); kept on rows without
  /// one so every status chip ends on the same edge.
  static const chevronSlot = 24.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = DshColors.of(context);
    final titleText = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodyLarge?.copyWith(fontSize: 15, height: 1.4, color: theme.colorScheme.onSurface),
    );
    return Semantics(
      button: onTap != null,
      label: l10n.botsAgentSemantics(title, stateLabel),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: EdgeInsets.fromLTRB(ListPageRow.horizontal + depth * indent, 10, ListPageRow.trailingPad, 10),
            child: Row(
              children: [
                SizedBox(
                  width: ListPageRow.glyphSlot,
                  child: Center(child: AgentAvatar(name, working: tone == StatusTone.busy)),
                ),
                const SizedBox(width: ListPageRow.gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (badge case final badge?)
                        Row(
                          children: [
                            Flexible(child: titleText),
                            const SizedBox(width: 8),
                            badge,
                          ],
                        )
                      else
                        titleText,
                      const SizedBox(height: 2),
                      DefaultTextStyle.merge(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.textTertiary),
                        child: subtitle,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                StatusChip(tone: tone, label: stateLabel),
                SizedBox(
                  width: chevronSlot,
                  child: onTap == null ? null : const Align(alignment: Alignment.centerRight, child: OverviewChevron()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


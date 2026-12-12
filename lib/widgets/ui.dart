import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../utils/format.dart';
import '../providers/app_state.dart';
import '../theme/stipa_theme.dart';

/// Surface card (Figma: radius/md–lg, color/surface).
class SCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double radius;
  final Border? border;
  final VoidCallback? onTap;

  const SCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Sp.s16),
    this.color,
    this.radius = Rd.lg,
    this.border,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? context.c.surface,
        borderRadius: BorderRadius.circular(radius),
        border: border,
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: box,
      ),
    );
  }
}

enum BtnStyle { primary, secondary, warning }

/// Figma component "Button": Style Primary / Secondary / Warning,
/// State Default / Pressed / Disabled.
class SButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final BtnStyle style;
  final IconData? icon;
  final double height;

  const SButton(
    this.label, {
    super.key,
    this.onTap,
    this.style = BtnStyle.primary,
    this.icon,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final enabled = onTap != null;
    final (bg, fg) = switch (style) {
      BtnStyle.primary => (c.accent, c.onAccent),
      BtnStyle.secondary => (c.surface2, c.text),
      BtnStyle.warning => (c.warning, c.onAccent),
    };
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Material(
        color: enabled ? bg : c.surface2,
        borderRadius: BorderRadius.circular(Rd.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(Rd.sm),
          onTap: onTap,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: enabled ? fg : c.text2),
                  const SizedBox(width: Sp.s8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: St.bodyStrong.copyWith(
                      color: enabled ? fg : c.text2,
                    ),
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

/// Figma "Badge": Count / Accent / Neutral / Success.
class SBadge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const SBadge(this.text, {super.key, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(Rd.full),
    ),
    child: Text(text, style: St.label.copyWith(color: fg)),
  );
}

/// Figma "Chip": Default / Selected.
class SChip extends StatelessWidget {
  final String label;
  final bool selected;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color? iconColor;

  const SChip(
    this.label, {
    super.key,
    this.selected = false,
    this.icon,
    this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: selected ? c.accent : c.surface,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? c.accent : c.line),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18,
                  color: selected ? c.onAccent : (iconColor ?? c.text),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: St.label.copyWith(color: selected ? c.onAccent : c.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Figma "Segmented".
class SSegmented extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  const SSegmented({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Rd.sm),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: i == index ? c.surface2 : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[i],
                    style: St.label.copyWith(
                      color: i == index ? c.text : c.text2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Rounded square with an icon (list rows, tiles).
class IconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final Color? bg;
  const IconBox(
    this.icon, {
    super.key,
    required this.color,
    this.size = 40,
    this.bg,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: bg ?? context.c.surface2,
      borderRadius: BorderRadius.circular(size * 0.3),
    ),
    child: Icon(icon, color: color, size: size * 0.5),
  );
}

class Track extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  const Track({
    super.key,
    required this.value,
    required this.color,
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height / 2),
    child: SizedBox(
      height: height,
      child: Stack(
        children: [
          Container(color: context.c.surface2),
          FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(color: color),
          ),
        ],
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const SectionTitle(this.text, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Sp.s8),
    child: Row(
      children: [
        Expanded(
          child: Text(text, style: St.heading.copyWith(color: context.c.text)),
        ),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              action!,
              style: St.label.copyWith(color: context.c.accentText),
            ),
          ),
      ],
    ),
  );
}

class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final int badge;
  final String? tooltip;
  const CircleIconButton(
    this.icon, {
    super.key,
    this.onTap,
    this.badge = 0,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 22, color: c.text),
              ),
              if (badge > 0)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: c.error,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$badge',
                      style: St.label.copyWith(
                        color: Colors.white,
                        fontSize: 11,
                        height: 1.2,
                      ),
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

/// Figma "AppBar · Back": back button, title, optional action.
class BackBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? action;
  const BackBar(this.title, {super.key, this.action});

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          CircleIconButton(
            Icons.arrow_back_rounded,
            tooltip: 'Назад',
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: Sp.s12),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: St.heading.copyWith(color: context.c.text),
            ),
          ),
          ?action,
        ],
      ),
    ),
  );
}

/// Figma "AppBar · Main": logo, notifications with a counter, avatar.
class MainBar extends StatelessWidget {
  final VoidCallback onBell;
  final VoidCallback onAvatar;
  const MainBar({super.key, required this.onBell, required this.onAvatar});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: Sp.s8),
          Expanded(
            child: Text('stipa', style: St.heading.copyWith(color: c.text)),
          ),
          CircleIconButton(
            Icons.notifications_none_rounded,
            tooltip: 'Уведомления',
            badge: s.unread,
            onTap: onBell,
          ),
          const SizedBox(width: Sp.s8),
          GestureDetector(
            onTap: onAvatar,
            child: CircleAvatar(
              radius: 22,
              backgroundColor: c.secondary,
              child: Text('ИК', style: St.label.copyWith(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ring with today's limit (Figma: Display 64 inside a lime arc).
class LimitRing extends StatelessWidget {
  final int left;
  final int limit;
  final double size;
  const LimitRing({
    super.key,
    required this.left,
    required this.limit,
    this.size = 210,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final over = left < 0;
    final frac = limit <= 0 ? 0.0 : (left / limit).clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: frac),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => CustomPaint(
          painter: _RingPainter(v, over ? c.warning : c.accent, c.surface2),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      money(left).replaceAll(' ₸', ''),
                      style: St.display.copyWith(
                        color: over ? c.warning : c.text,
                        fontSize: 56,
                      ),
                    ),
                  ),
                ),
                Text(
                  over ? 'перерасход, ₸' : 'из ${money(limit)} на день',
                  style: St.caption.copyWith(color: c.text2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  final Color track;
  _RingPainter(this.value, this.color, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    if (value > 0) {
      canvas.drawArc(r, -math.pi / 2, math.pi * 2 * value, false, arc);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color || old.track != track;
}

/// Figma "ExpenseRow".
class ExpenseRow extends StatelessWidget {
  final Expense e;
  final DateTime today;
  const ExpenseRow(this.e, {super.key, required this.today});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = DateTime(e.at.year, e.at.month, e.at.day);
    final diff = today.difference(d).inDays;
    final when = diff == 0
        ? 'Сегодня, ${hm(e.at)}'
        : diff == 1
        ? 'Вчера'
        : '${e.at.day} ${monthsGen[e.at.month - 1]}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          IconBox(e.category.icon, color: e.category.color(c)),
          const SizedBox(width: Sp.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: St.bodyStrong.copyWith(color: c.text),
                ),
                Text(
                  '$when · ${e.category.label}',
                  style: St.caption.copyWith(color: c.text2),
                ),
              ],
            ),
          ),
          Text(
            '−${money(e.amount)}',
            style: St.bodyStrong.copyWith(color: c.text),
          ),
        ],
      ),
    );
  }
}

/// Figma "ListRow": Setting / Notification / Navigation.
class ListRow extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  const ListRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SCard(
      onTap: onTap,
      radius: Rd.md,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconBox(icon, color: iconColor ?? c.text2),
          const SizedBox(width: Sp.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: St.bodyStrong.copyWith(color: c.text)),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: St.caption.copyWith(color: c.text2),
                  ),
              ],
            ),
          ),
          trailing ??
              (onTap != null
                  ? Icon(Icons.chevron_right_rounded, color: c.text2)
                  : const SizedBox.shrink()),
        ],
      ),
    );
  }
}

/// Figma "ClassCard": Upcoming / Now / Done / Changed.
class ClassCard extends StatelessWidget {
  final ClassItem item;
  final DateTime now;
  const ClassCard(this.item, {super.key, required this.now});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final st = item.stateAt(now);
    final mins = item.start.difference(now).inMinutes;
    final (barColor, badgeText, badgeBg, badgeFg) = switch (st) {
      ClassState.now => (c.accent, 'Сейчас', c.accent, c.onAccent),
      ClassState.done => (c.line, 'Прошла', c.surface2, c.text2),
      ClassState.changed => (c.warning, 'Перенос', c.warning, c.onAccent),
      ClassState.upcoming => (
        c.secondary,
        mins < 60 ? 'Через $mins мин' : 'В ${hm(item.start)}',
        c.surface2,
        c.text2,
      ),
    };
    return Opacity(
      opacity: st == ClassState.done ? 0.55 : 1,
      child: SCard(
        radius: Rd.md,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: Sp.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${hm(item.start)} – ${hm(item.end)}',
                      style: St.label.copyWith(color: c.text2),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.title,
                      style: St.bodyStrong.copyWith(color: c.text),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.changeNote ?? '${item.room} · ${item.teacher}',
                      style: St.caption.copyWith(
                        color: item.changeNote != null && st != ClassState.done
                            ? c.warning
                            : c.text2,
                      ),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.topRight,
                child: SBadge(badgeText, bg: badgeBg, fg: badgeFg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Figma "SportSlot": Available / Booked / Full.
class SportSlotCard extends StatelessWidget {
  final SportSlot slot;
  final VoidCallback onBook;
  final VoidCallback onCancel;
  final VoidCallback onWaitlist;
  const SportSlotCard(
    this.slot, {
    super.key,
    required this.onBook,
    required this.onCancel,
    required this.onWaitlist,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = slot;
    final frac = s.taken / s.capacity;
    final label = s.booked
        ? 'Ты записан · свободно ${s.left} из ${s.capacity}'
        : s.left <= 0
        ? 'Мест нет · 0 из ${s.capacity}'
        : 'Осталось ${s.left} из ${s.capacity}';
    return SCard(
      radius: Rd.md,
      border: s.booked ? Border.all(color: c.accent, width: 1.5) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBox(
                Icons.sports_volleyball_outlined,
                color: c.catTransport,
                size: 44,
              ),
              const SizedBox(width: Sp.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.title, style: St.bodyStrong.copyWith(color: c.text)),
                    Text(
                      '${hm(s.start)} – ${hm(s.end)} · ${s.place}',
                      style: St.caption.copyWith(color: c.text2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Sp.s12),
          Track(
            value: frac,
            color: s.left <= 0 && !s.booked ? c.error : c.accent,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: St.caption.copyWith(
              color: s.left <= 0 && !s.booked ? c.error : c.text2,
            ),
          ),
          const SizedBox(height: Sp.s12),
          if (s.booked)
            SButton(
              'Отменить запись',
              style: BtnStyle.secondary,
              height: 44,
              onTap: onCancel,
            )
          else if (s.left <= 0)
            SButton(
              s.waiting ? 'Ты в листе ожидания' : 'В лист ожидания',
              style: BtnStyle.secondary,
              icon: s.waiting ? Icons.check_rounded : null,
              height: 44,
              onTap: onWaitlist,
            )
          else
            SButton('Записаться', height: 44, onTap: onBook),
        ],
      ),
    );
  }
}

/// Figma "OrderStatus" stepper.
class OrderStepper extends StatelessWidget {
  final int step;
  const OrderStepper({super.key, required this.step});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    const labels = ['Принят', 'Готовится', 'Готов'];
    final children = <Widget>[];
    for (var i = 0; i < 3; i++) {
      final done = i <= step;
      children.add(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: done ? c.accent : c.surface2,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: done
                  ? Icon(Icons.check_rounded, size: 18, color: c.onAccent)
                  : Text('${i + 1}', style: St.label.copyWith(color: c.text2)),
            ),
            const SizedBox(height: 8),
            Text(
              labels[i],
              style: St.label.copyWith(color: done ? c.text : c.text2),
            ),
          ],
        ),
      );
      if (i < 2) {
        children.add(
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 26),
              child: Container(height: 2, color: i < step ? c.accent : c.line),
            ),
          ),
        );
      }
    }
    return Row(children: children);
  }
}

/// A stand-in QR code drawn from the order number (no package needed).
class FakeQr extends StatelessWidget {
  final int seed;
  final double size;
  const FakeQr({super.key, required this.seed, this.size = 150});

  @override
  Widget build(BuildContext context) => Container(
    width: size + 24,
    height: size + 24,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(Rd.md),
    ),
    child: CustomPaint(painter: _QrPainter(seed)),
  );
}

class _QrPainter extends CustomPainter {
  final int seed;
  _QrPainter(this.seed);

  @override
  void paint(Canvas canvas, Size size) {
    const n = 21;
    final cell = size.width / n;
    final p = Paint()..color = const Color(0xFF0E0F11);
    final rnd = math.Random(seed);
    bool finder(int x, int y) {
      bool inBox(int ox, int oy) {
        final dx = x - ox, dy = y - oy;
        if (dx < 0 || dy < 0 || dx > 6 || dy > 6) return false;
        return dx == 0 ||
            dy == 0 ||
            dx == 6 ||
            dy == 6 ||
            (dx >= 2 && dx <= 4 && dy >= 2 && dy <= 4);
      }

      return inBox(0, 0) || inBox(n - 7, 0) || inBox(0, n - 7);
    }

    bool reserved(int x, int y) =>
        (x < 8 && y < 8) || (x > n - 9 && y < 8) || (x < 8 && y > n - 9);

    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final on = reserved(x, y) ? finder(x, y) : rnd.nextBool();
        if (on) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.seed != seed;
}

/// Figma "Modal": Confirm / Warning. Returns true when confirmed.
Future<bool> showStipaModal(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  bool warning = false,
  String cancel = 'Отмена',
}) async {
  final res = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (ctx) {
      final c = ctx.c;
      return Dialog(
        backgroundColor: c.surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Rd.xl),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Sp.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: c.surface2,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  warning ? Icons.warning_amber_rounded : Icons.check_rounded,
                  color: warning ? c.warning : c.success,
                ),
              ),
              const SizedBox(height: Sp.s16),
              Text(title, style: St.heading.copyWith(color: c.text)),
              const SizedBox(height: Sp.s8),
              Text(body, style: St.body.copyWith(color: c.text2)),
              const SizedBox(height: Sp.s24),
              Row(
                children: [
                  Expanded(
                    child: SButton(
                      cancel,
                      style: BtnStyle.secondary,
                      height: 48,
                      onTap: () => Navigator.pop(ctx, false),
                    ),
                  ),
                  const SizedBox(width: Sp.s12),
                  Expanded(
                    child: SButton(
                      confirm,
                      style: warning ? BtnStyle.warning : BtnStyle.primary,
                      height: 48,
                      onTap: () => Navigator.pop(ctx, true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return res ?? false;
}

/// Figma "Toast": dark pill with an action, used instead of a SnackBar.
void showToast(
  BuildContext context,
  String title, {
  String? subtitle,
  String? action,
  VoidCallback? onAction,
}) {
  final c = context.c;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Rd.md),
        ),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: c.accent),
            const SizedBox(width: Sp.s12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: St.bodyStrong.copyWith(color: c.text)),
                  if (subtitle != null)
                    Text(subtitle, style: St.caption.copyWith(color: c.text2)),
                ],
              ),
            ),
          ],
        ),
        action: action == null
            ? null
            : SnackBarAction(
                label: action,
                textColor: c.accentText,
                onPressed: onAction ?? () {},
              ),
      ),
    );
}

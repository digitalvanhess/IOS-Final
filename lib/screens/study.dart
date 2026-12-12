import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../utils/format.dart';
import '../providers/app_state.dart';
import '../theme/stipa_theme.dart';
import '../widgets/ui.dart';

/// Figma S5 "Учёба · Расписание".
class StudyScreen extends StatelessWidget {
  const StudyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final classes = s.classesFor(s.selectedDay);
    final window = s.selectedDay == 0 ? s.nextWindow : null;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text('Расписание', style: St.title.copyWith(color: c.text)),
          const SizedBox(height: Sp.s12),
          SizedBox(
            height: 64,
            child: Row(
              children: [
                for (var i = 0; i < 6; i++) ...[
                  Expanded(child: _DayButton(offset: i)),
                  if (i < 5) const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: Sp.s12),
          if (window != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: c.surface2,
                borderRadius: BorderRadius.circular(Rd.sm),
              ),
              child: Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 18, color: c.accentText),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Окно ${window.$2.inMinutes ~/ 60} ч ${window.$2.inMinutes % 60} мин с ${hm(window.$1)} — успеешь пообедать',
                      style: St.caption.copyWith(color: c.text),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: Sp.s12),
          if (classes.isEmpty)
            SCard(
              child: Column(
                children: [
                  Icon(Icons.weekend_outlined, size: 40, color: c.text2),
                  const SizedBox(height: 8),
                  Text(
                    'Пар нет — выходной',
                    style: St.bodyStrong.copyWith(color: c.text),
                  ),
                ],
              ),
            )
          else
            for (final cl in classes) ...[
              ClassCard(cl, now: s.now),
              const SizedBox(height: Sp.s12),
            ],
          const SectionTitle('Спорт и физкультура'),
          const SizedBox(height: Sp.s8),
          ListRow(
            key: const Key('open-sport'),
            icon: Icons.sports_volleyball_outlined,
            iconColor: c.catTransport,
            title: 'Секции и запись',
            subtitle: 'Зачёт: ${s.attendance} из ${s.attendanceNeeded} занятий',
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SportScreen())),
          ),
        ],
      ),
    );
  }
}

class _DayButton extends StatelessWidget {
  final int offset;
  const _DayButton({required this.offset});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final d = s.today.add(Duration(days: offset));
    final on = s.selectedDay == offset;
    return Material(
      color: on ? c.accent : c.surface,
      borderRadius: BorderRadius.circular(Rd.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(Rd.md),
        onTap: () => s.selectDay(offset),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              weekdaysShort[d.weekday - 1],
              style: St.caption.copyWith(color: on ? c.onAccent : c.text2),
            ),
            Text(
              '${d.day}',
              style: St.bodyStrong.copyWith(color: on ? c.onAccent : c.text),
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma S6 "Спорт · Секции".
class SportScreen extends StatefulWidget {
  const SportScreen({super.key});

  @override
  State<SportScreen> createState() => _SportScreenState();
}

class _SportScreenState extends State<SportScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final todayEnd = s.today.add(const Duration(days: 1));
    final slots = switch (_tab) {
      0 => s.sport.where((x) => x.start.isBefore(todayEnd)).toList(),
      1 => s.sport,
      _ => s.sport.where((x) => x.booked || x.waiting).toList(),
    };
    return Scaffold(
      appBar: const BackBar('Спорт'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Физкультура · зачёт',
                        style: St.bodyStrong.copyWith(color: c.text),
                      ),
                    ),
                    Text(
                      '${s.attendance} / ${s.attendanceNeeded}',
                      style: St.heading.copyWith(color: c.accentText),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Track(
                  value: s.attendance / s.attendanceNeeded,
                  color: c.accent,
                  height: 8,
                ),
                const SizedBox(height: 8),
                Text(
                  'Осталось ${s.attendanceNeeded - s.attendance} ${plural(s.attendanceNeeded - s.attendance, 'занятие', 'занятия', 'занятий')} до зачёта · отметка по QR в зале',
                  style: St.caption.copyWith(color: c.text2),
                ),
              ],
            ),
          ),
          const SizedBox(height: Sp.s12),
          SSegmented(
            labels: const ['Сегодня', 'Неделя', 'Мои записи'],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: Sp.s12),
          if (slots.isEmpty)
            SCard(
              child: Text(
                'Записей пока нет. Выбери секцию во вкладке «Сегодня».',
                style: St.body.copyWith(color: c.text2),
              ),
            ),
          for (final slot in slots) ...[
            SportSlotCard(
              slot,
              onBook: () async {
                final ok = await showStipaModal(
                  context,
                  title: 'Записаться на ${slot.title.toLowerCase()}?',
                  body:
                      '${hm(slot.start)} · ${slot.place}. Останется ${slot.left - 1} из ${slot.capacity} мест.',
                  confirm: 'Записаться',
                );
                if (ok) s.book(slot);
              },
              onCancel: () => s.cancelBooking(slot),
              onWaitlist: () => s.toggleWaitlist(slot),
            ),
            const SizedBox(height: Sp.s12),
          ],
        ],
      ),
    );
  }
}

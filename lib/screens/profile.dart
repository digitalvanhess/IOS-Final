import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../utils/format.dart';
import '../providers/app_state.dart';
import '../theme/stipa_theme.dart';
import '../widgets/ui.dart';
import 'money.dart';

/// Figma S10 "Профиль и настройки".
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    void push(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          SCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: c.secondary,
                  child: Text(
                    'ИК',
                    style: St.heading.copyWith(color: Colors.white),
                  ),
                ),
                const SizedBox(width: Sp.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.fullName,
                        style: St.heading.copyWith(color: c.text),
                      ),
                      Text(
                        'Narxoz · Цифровая инженерия · 3 курс',
                        style: St.caption.copyWith(color: c.text2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Sp.s12),
          Row(
            children: [
              for (final (v, l) in [
                ('${s.gpa}', 'GPA'),
                ('${s.attendance}/${s.attendanceNeeded}', 'Спорт'),
                ('${s.bonusPoints}', 'Баллы'),
              ]) ...[
                Expanded(
                  child: SCard(
                    radius: Rd.md,
                    child: Column(
                      children: [
                        Text(
                          v,
                          style: St.heading.copyWith(color: c.accentText),
                        ),
                        Text(l, style: St.caption.copyWith(color: c.text2)),
                      ],
                    ),
                  ),
                ),
                if (l != 'Баллы') const SizedBox(width: Sp.s12),
              ],
            ],
          ),
          const SectionTitle('Деньги'),
          const SizedBox(height: Sp.s8),
          ListRow(
            icon: Icons.payments_outlined,
            iconColor: c.success,
            title: 'Стипендия и доходы',
            subtitle:
                'Следующая выплата ${s.nextPayment.day} ${monthsGen[s.nextPayment.month - 1]}',
            onTap: () => push(const StipendScreen()),
          ),
          const SizedBox(height: Sp.s8),
          ListRow(
            icon: Icons.pie_chart_outline_rounded,
            iconColor: c.catFood,
            title: 'Траты и бюджеты',
            subtitle: 'Прогноз, категории, история',
            onTap: () => push(const OverviewScreen()),
          ),
          const SectionTitle('Настройки'),
          const SizedBox(height: Sp.s8),
          ListRow(
            icon: Icons.notifications_none_rounded,
            title: 'Уведомления',
            subtitle: 'Пары, заказы, спорт (о деньгах — всегда)',
            trailing: Switch(
              value: s.pushEnabled,
              activeThumbColor: c.onAccent,
              activeTrackColor: c.accent,
              onChanged: s.setPush,
            ),
          ),
          const SizedBox(height: Sp.s8),
          ListRow(
            icon: Icons.dark_mode_outlined,
            title: 'Тёмная тема',
            subtitle: 'Светлая тема — для дня и проектора',
            trailing: Switch(
              value: s.isDark,
              activeThumbColor: c.onAccent,
              activeTrackColor: c.accent,
              onChanged: (_) => s.toggleTheme(),
            ),
          ),
          const SizedBox(height: Sp.s8),
          ListRow(
            icon: Icons.mark_email_unread_outlined,
            title: 'Центр уведомлений',
            subtitle: s.unread > 0
                ? 'Непрочитанных: ${s.unread}'
                : 'Всё прочитано',
            onTap: () => push(const NotificationsScreen()),
          ),
          const SizedBox(height: Sp.s8),
          ListRow(
            icon: Icons.logout_rounded,
            iconColor: c.error,
            title: 'Выйти из аккаунта',
            subtitle: s.email,
            onTap: s.logout,
          ),
        ],
      ),
    );
  }
}

/// Figma S11 "Уведомления".
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final list = s.notifications
        .where(
          (n) => switch (_tab) {
            1 => n.kind == NoteKind.study || n.kind == NoteKind.sport,
            2 => n.kind == NoteKind.money || n.kind == NoteKind.food,
            _ => true,
          },
        )
        .toList();
    IconData icon(NoteKind k) => switch (k) {
      NoteKind.money => Icons.payments_outlined,
      NoteKind.study => Icons.menu_book_outlined,
      NoteKind.food => Icons.restaurant_rounded,
      NoteKind.sport => Icons.sports_volleyball_outlined,
    };
    return Scaffold(
      appBar: BackBar(
        'Уведомления',
        action: s.unread > 0
            ? TextButton(
                onPressed: s.markAllRead,
                child: Text(
                  'Прочитать все',
                  style: St.label.copyWith(color: c.accentText),
                ),
              )
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SSegmented(
            labels: const ['Все', 'Учёба', 'Деньги'],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          const SizedBox(height: Sp.s12),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Column(
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 40,
                    color: c.text2,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Здесь пока пусто',
                    style: St.bodyStrong.copyWith(color: c.text2),
                  ),
                ],
              ),
            ),
          for (final n in list) ...[
            Opacity(
              opacity: n.read ? 0.65 : 1,
              child: ListRow(
                icon: icon(n.kind),
                iconColor: n.read ? c.text2 : c.accentText,
                title: n.title,
                subtitle: '${n.body} · ${hm(n.at)}',
                trailing: n.read
                    ? null
                    : Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: c.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: Sp.s8),
          ],
        ],
      ),
    );
  }
}

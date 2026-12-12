import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../utils/format.dart';
import '../providers/app_state.dart';
import '../theme/stipa_theme.dart';
import '../widgets/ui.dart';

/// Figma P5 "Сотрудник кафетерия · заказы".
class VendorScreen extends StatefulWidget {
  const VendorScreen({super.key});

  @override
  State<VendorScreen> createState() => _VendorScreenState();
}

class _VendorScreenState extends State<VendorScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final active = s.vendorQueue
        .where(
          (o) =>
              o.status == OrderStatus.accepted ||
              o.status == OrderStatus.cooking,
        )
        .toList();
    final ready = s.vendorQueue
        .where(
          (o) =>
              o.status == OrderStatus.ready || o.status == OrderStatus.issued,
        )
        .toList();
    final list = _tab == 0 ? active : ready;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Заказы · 1 корпус',
                        style: St.title.copyWith(color: c.text),
                      ),
                      Text(
                        'Сотрудник кафетерия',
                        style: St.caption.copyWith(color: c.text2),
                      ),
                    ],
                  ),
                ),
                CircleIconButton(
                  Icons.logout_rounded,
                  tooltip: 'Выйти',
                  onTap: s.logout,
                ),
              ],
            ),
            const SizedBox(height: Sp.s16),
            SSegmented(
              labels: [
                'В работе · ${active.length}',
                'Готовы · ${ready.length}',
              ],
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            const SizedBox(height: Sp.s12),
            if (list.isEmpty)
              SCard(
                child: Text('Пусто', style: St.body.copyWith(color: c.text2)),
              ),
            for (final o in list) ...[
              SCard(
                radius: Rd.md,
                border: o.status == OrderStatus.accepted
                    ? Border.all(color: c.accent, width: 1.5)
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Заказ #${o.number}',
                            style: St.bodyStrong.copyWith(color: c.text),
                          ),
                        ),
                        SBadge(
                          'к ${hm(o.pickupAt)}',
                          bg: o.status == OrderStatus.accepted
                              ? c.accent
                              : c.surface2,
                          fg: o.status == OrderStatus.accepted
                              ? c.onAccent
                              : c.text2,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(o.summary, style: St.body.copyWith(color: c.text2)),
                    Text(
                      'Статус для студента: ${o.status.label}',
                      style: St.caption.copyWith(color: c.accentText),
                    ),
                    if (o.status == OrderStatus.accepted ||
                        o.status == OrderStatus.cooking) ...[
                      const SizedBox(height: Sp.s12),
                      Row(
                        children: [
                          if (o.status == OrderStatus.accepted) ...[
                            Expanded(
                              child: SButton(
                                'Готовлю',
                                style: BtnStyle.secondary,
                                height: 44,
                                onTap: () =>
                                    s.setOrderStatus(o, OrderStatus.cooking),
                              ),
                            ),
                            const SizedBox(width: Sp.s12),
                          ],
                          Expanded(
                            child: SButton(
                              'Готово',
                              height: 44,
                              onTap: () =>
                                  s.setOrderStatus(o, OrderStatus.ready),
                            ),
                          ),
                        ],
                      ),
                    ] else if (o.status == OrderStatus.ready) ...[
                      const SizedBox(height: Sp.s12),
                      SButton(
                        'Выдан по QR',
                        style: BtnStyle.secondary,
                        height: 44,
                        onTap: () => s.setOrderStatus(o, OrderStatus.issued),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: Sp.s12),
            ],
            const SectionTitle('Стоп-лист'),
            const SizedBox(height: Sp.s8),
            for (final m in AppState.menu.where((m) => !m.inStock))
              ListRow(
                icon: Icons.block_rounded,
                iconColor: c.error,
                title: m.title,
                subtitle: 'Нет в наличии · скрыто для заказа',
              ),
          ],
        ),
      ),
    );
  }
}

/// Figma S13 "Админ · Панель деканата".
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final fill =
        s.sport.fold(0, (a, x) => a + x.taken) *
        100 ~/
        s.sport.fold(0, (a, x) => a + x.capacity);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Панель администратора',
                    style: St.title.copyWith(color: c.text),
                  ),
                ),
                CircleIconButton(
                  Icons.logout_rounded,
                  tooltip: 'Выйти',
                  onTap: s.logout,
                ),
              ],
            ),
            const SizedBox(height: Sp.s16),
            Row(
              children: [
                for (final (v, l) in [
                  ('1 248', 'студентов'),
                  ('${s.vendorQueue.length}', 'заказов сегодня'),
                  ('$fill%', 'заполн. секций'),
                ]) ...[
                  Expanded(
                    child: SCard(
                      radius: Rd.md,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                  if (l != 'заполн. секций') const SizedBox(width: Sp.s12),
                ],
              ],
            ),
            const SectionTitle('Пары сегодня · группа ЦИ-23-1'),
            const SizedBox(height: Sp.s8),
            for (final cl in s.todayClasses) ...[
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => MoveClassScreen(item: cl)),
                ),
                child: ClassCard(cl, now: s.now),
              ),
              const SizedBox(height: Sp.s8),
            ],
            Text(
              'Нажми на пару, чтобы перенести её в другую аудиторию',
              style: St.caption.copyWith(color: c.text2),
            ),
            const SectionTitle('Управление'),
            const SizedBox(height: Sp.s8),
            for (final (t, sub, i) in [
              (
                'Стипендии',
                'Начисления на ${s.nextPayment.day} ${monthsGen[s.nextPayment.month - 1]}',
                Icons.payments_outlined,
              ),
              (
                'Спортивные секции',
                '${s.sport.length} слота · тренеры и лимиты мест',
                Icons.sports_volleyball_outlined,
              ),
              (
                'Точки и магазин',
                '2 кафетерия · мерч · сотрудники',
                Icons.storefront_outlined,
              ),
              (
                'Пользователи и роли',
                'Студенты, сотрудники, тренеры',
                Icons.group_outlined,
              ),
            ]) ...[
              ListRow(icon: i, title: t, subtitle: sub),
              const SizedBox(height: Sp.s8),
            ],
          ],
        ),
      ),
    );
  }
}

/// Figma S14 "Админ · Перенос пары".
class MoveClassScreen extends StatefulWidget {
  final ClassItem item;
  const MoveClassScreen({super.key, required this.item});

  @override
  State<MoveClassScreen> createState() => _MoveClassScreenState();
}

class _MoveClassScreenState extends State<MoveClassScreen> {
  static const rooms = [
    'Корпус 1 · ауд. 112',
    'Корпус 1 · ауд. 214',
    'Корпус 2 · ауд. 305',
    'Корпус 3 · ауд. 118',
    'Онлайн · Teams',
  ];
  late String _room;
  final _reason = TextEditingController(text: 'Ремонт в аудитории');
  bool _push = true;

  @override
  void initState() {
    super.initState();
    _room = rooms.firstWhere((r) => r != widget.item.room);
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.read<AppState>();
    final busy = s.todayClasses.any(
      (x) =>
          x != widget.item &&
          x.room == _room &&
          x.start.isBefore(widget.item.end) &&
          widget.item.start.isBefore(x.end),
    );
    return Scaffold(
      appBar: const BackBar('Перенос пары'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          ClassCard(widget.item, now: s.now),
          const SizedBox(height: Sp.s16),
          Text('Новая аудитория', style: St.label.copyWith(color: c.text2)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(Rd.sm),
              border: Border.all(color: busy ? c.error : c.line),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _room,
                isExpanded: true,
                dropdownColor: c.surface2,
                style: St.body.copyWith(color: c.text),
                items: [
                  for (final r in rooms.where((r) => r != widget.item.room))
                    DropdownMenuItem(value: r, child: Text(r)),
                ],
                onChanged: (v) => setState(() => _room = v ?? _room),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            busy ? 'Аудитория занята в это время' : 'Аудитория свободна',
            style: St.caption.copyWith(color: busy ? c.error : c.success),
          ),
          const SizedBox(height: Sp.s16),
          Text(
            'Причина (видят студенты)',
            style: St.label.copyWith(color: c.text2),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _reason,
            maxLength: 80,
            style: St.body.copyWith(color: c.text),
            decoration: InputDecoration(
              filled: true,
              fillColor: c.surface,
              counterStyle: St.caption.copyWith(color: c.text2),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Rd.sm),
                borderSide: BorderSide(color: c.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Rd.sm),
                borderSide: BorderSide(color: c.accent, width: 2),
              ),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _push,
            activeThumbColor: c.onAccent,
            activeTrackColor: c.accent,
            title: Text(
              'Отправить push-уведомление группе',
              style: St.body.copyWith(color: c.text),
            ),
            onChanged: (v) => setState(() => _push = v),
          ),
          const SizedBox(height: Sp.s16),
          SButton(
            'Опубликовать изменение',
            onTap: busy
                ? null
                : () {
                    s.moveClass(
                      widget.item,
                      _room,
                      _reason.text.trim(),
                      notifyGroup: _push,
                    );
                    Navigator.pop(context);
                    showToast(
                      context,
                      'Изменение опубликовано',
                      subtitle: _push
                          ? 'Группа получит уведомление'
                          : 'Без уведомления',
                    );
                  },
          ),
          const SizedBox(height: Sp.s12),
          SButton(
            'Отмена',
            style: BtnStyle.secondary,
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

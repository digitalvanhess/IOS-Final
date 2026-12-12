import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../utils/format.dart';
import '../providers/app_state.dart';
import '../theme/stipa_theme.dart';
import '../widgets/ui.dart';

Future<void> openAddExpense(BuildContext context) async {
  final saved = await Navigator.of(context).push<Expense>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const AddExpenseScreen(),
    ),
  );
  if (saved != null && context.mounted) {
    final s = context.read<AppState>();
    showToast(
      context,
      'Расход сохранён',
      subtitle: '${saved.title} · −${money(saved.amount)}',
      action: 'Отменить',
      onAction: () => s.removeExpense(saved),
    );
  }
}

/// Figma 02 · "Новый расход": keypad, categories, live preview, overspend.
class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  String _digits = '';
  Category? _cat;

  int get _amount => int.tryParse(_digits) ?? 0;

  void _press(String k) {
    setState(() {
      if (k == '⌫') {
        if (_digits.isNotEmpty) {
          _digits = _digits.substring(0, _digits.length - 1);
        }
      } else if (_digits.length < 7 && !(_digits.isEmpty && k == '0')) {
        _digits += k;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final amount = _amount;
    final over = amount > 0 && s.exceedsToday(amount);
    final leftAfter = s.dailyLeft - amount;
    final canSave = amount > 0 && _cat != null;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          CircleIconButton(
            Icons.close_rounded,
            tooltip: 'Закрыть',
            onTap: () => Navigator.pop(context),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Новый расход',
              style: St.bodyStrong.copyWith(color: c.text),
            ),
          ),
          SBadge('Сегодня', bg: c.surface, fg: c.text2),
        ],
      ),
    );

    final details = <Widget>[
      const SizedBox(height: 8),
      Center(
        child: FittedBox(
          child: Text(
            amount == 0 ? '0 ₸' : money(amount),
            key: const Key('amount'),
            style: St.display.copyWith(
              color: over ? c.warning : (amount == 0 ? c.text2 : c.text),
            ),
          ),
        ),
      ),
      Center(
        child: Text(
          amount == 0
              ? 'Сколько потратил?'
              : s.dailyLimit > 0
              ? '≈ ${(amount * 100 / s.dailyLimit).round()}% дневного лимита'
              : '',
          style: St.caption.copyWith(color: c.text2),
        ),
      ),
      const SizedBox(height: Sp.s16),
      Text('Категория', style: St.label.copyWith(color: c.text2)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final cat in Category.values)
            SChip(
              cat.label,
              key: Key('cat-${cat.name}'),
              icon: cat.icon,
              iconColor: cat.color(c),
              selected: _cat == cat,
              onTap: () => setState(() => _cat = cat),
            ),
        ],
      ),
      const SizedBox(height: Sp.s16),
      if (amount == 0)
        SCard(
          radius: Rd.md,
          child: Row(
            children: [
              Icon(Icons.schedule_rounded, color: c.text2),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Введите сумму — сразу покажем, сколько останется на сегодня',
                  style: St.caption.copyWith(color: c.text2),
                ),
              ),
            ],
          ),
        )
      else if (!over)
        SCard(
          radius: Rd.md,
          color: c.accent.withValues(alpha: 0.10),
          border: Border.all(color: c.accent.withValues(alpha: 0.4)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Останется на сегодня',
                style: St.caption.copyWith(color: c.text2),
              ),
              Text(
                money(leftAfter),
                style: St.title.copyWith(color: c.accentText),
              ),
              Text(
                'Лимит на завтра не изменится — ${money(s.upcomingLimit)}',
                style: St.caption.copyWith(color: c.text2),
              ),
            ],
          ),
        )
      else
        SCard(
          key: const Key('overspend'),
          radius: Rd.md,
          color: c.warning.withValues(alpha: 0.10),
          border: Border.all(color: c.warning.withValues(alpha: 0.5)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: c.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Превышение на ${money(amount - s.dailyLeft)}',
                      style: St.bodyStrong.copyWith(color: c.warning),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Лимит на следующие ${s.daysLeft - 1} ${plural(s.daysLeft - 1, 'день', 'дня', 'дней')} снизится '
                'с ${money(s.upcomingLimit)} до ${money(s.upcomingLimitAfter(amount))}. '
                'Проверьте сумму — возможно, лишний ноль.',
                style: St.caption.copyWith(color: c.text),
              ),
            ],
          ),
        ),
    ];

    final saveButton = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: SButton(
        over ? 'Всё равно сохранить' : 'Сохранить расход',
        key: const Key('save-expense'),
        style: over ? BtnStyle.warning : BtnStyle.primary,
        onTap: canSave
            ? () {
                final e = s.addExpense(amount, _cat!);
                Navigator.pop(context, e);
              }
            : null,
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            // Phone in landscape: there is no room for the keypad under the
            // list, so the whole screen scrolls as one list (no overflow).
            if (box.maxHeight < 560) {
              return ListView(
                children: [
                  header,
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: details),
                  ),
                  _Keypad(onKey: _press),
                  saveButton,
                ],
              );
            }
            return Column(
              children: [
                header,
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: details,
                  ),
                ),
                _Keypad(onKey: _press),
                saveButton,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  final ValueChanged<String> onKey;
  const _Keypad({required this.onKey});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '000', '0', '⌫'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.6,
        children: [
          for (final k in keys)
            Material(
              color: c.surface,
              borderRadius: BorderRadius.circular(Rd.sm),
              child: InkWell(
                key: Key('key-$k'),
                borderRadius: BorderRadius.circular(Rd.sm),
                onTap: () {
                  if (k == '000') {
                    onKey('0');
                    onKey('0');
                    onKey('0');
                  } else {
                    onKey(k);
                  }
                },
                child: Center(
                  child: k == '⌫'
                      ? Icon(Icons.backspace_outlined, color: c.text)
                      : Text(k, style: St.key.copyWith(color: c.text)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Figma 06 "Обзор" + S9 "Трекер трат · Бюджеты".
class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key});

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  int _period = 1; // 0 week, 1 month

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final from = _period == 0
        ? s.today.subtract(const Duration(days: 6))
        : s.today.subtract(const Duration(days: 29));
    final totals = s.totalsSince(from);
    final sum = totals.values.fold(0, (a, b) => a + b);
    final cats = Category.values.where((x) => (totals[x] ?? 0) > 0).toList()
      ..sort((a, b) => (totals[b] ?? 0).compareTo(totals[a] ?? 0));
    final runOut = s.runOutDate;
    final list = s.expensesSince(from);
    return Scaffold(
      appBar: const BackBar('Траты и бюджеты'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SSegmented(
            labels: const ['Неделя', 'Месяц'],
            index: _period,
            onChanged: (i) => setState(() => _period = i),
          ),
          const SizedBox(height: Sp.s12),
          SCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _period == 0 ? 'Потрачено за 7 дней' : 'Потрачено за 30 дней',
                  style: St.caption.copyWith(color: c.text2),
                ),
                Text(money(sum), style: St.title.copyWith(color: c.text)),
                const SizedBox(height: Sp.s12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      children: [
                        for (final cat in cats)
                          Expanded(
                            flex: totals[cat]!,
                            child: Container(color: cat.color(c)),
                          ),
                        if (cats.isEmpty)
                          Expanded(child: Container(color: c.surface2)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Sp.s12),
          SCard(
            child: Row(
              children: [
                Icon(
                  runOut == null
                      ? Icons.check_circle_outline_rounded
                      : Icons.warning_amber_rounded,
                  color: runOut == null ? c.success : c.warning,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        runOut == null
                            ? 'Темп в норме: денег хватит до стипендии'
                            : 'Прогноз: деньги закончатся ${runOut.day} ${monthsGen[runOut.month - 1]}',
                        style: St.bodyStrong.copyWith(color: c.text),
                      ),
                      Text(
                        'В среднем ${money(s.avgPerDay)} в день, лимит ${money(s.dailyLimit)}',
                        style: St.caption.copyWith(color: c.text2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Бюджеты по категориям'),
          const SizedBox(height: Sp.s8),
          for (final cat in Category.values) ...[
            _BudgetRow(
              cat: cat,
              spent:
                  s.totalsSince(
                    s.today.subtract(const Duration(days: 29)),
                  )[cat] ??
                  0,
            ),
            const SizedBox(height: Sp.s8),
          ],
          const SectionTitle('История'),
          for (final e in list)
            Dismissible(
              key: ValueKey(e.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(
                  color: c.error,
                  borderRadius: BorderRadius.circular(Rd.md),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.white,
                ),
              ),
              onDismissed: (_) {
                s.removeExpense(e);
                showToast(
                  context,
                  'Расход удалён',
                  subtitle: '${e.title} · ${money(e.amount)}',
                  action: 'Вернуть',
                  onAction: () => s.restoreExpense(e),
                );
              },
              child: ExpenseRow(e, today: s.today),
            ),
        ],
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  final Category cat;
  final int spent;
  const _BudgetRow({required this.cat, required this.spent});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final limit = cat.monthlyBudget;
    final over = spent > limit;
    return SCard(
      radius: Rd.md,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: cat.color(c),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  cat.label,
                  style: St.bodyStrong.copyWith(color: c.text),
                ),
              ),
              // scaleDown: on a narrow phone the numbers get a bit
              // smaller instead of overflowing.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${money(spent)} / ${money(limit)}',
                    style: St.label.copyWith(color: over ? c.error : c.text2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Track(value: spent / limit, color: over ? c.error : cat.color(c)),
        ],
      ),
    );
  }
}

/// Figma S4 "Стипендия и доходы".
class StipendScreen extends StatelessWidget {
  const StipendScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = context.watch<AppState>();
    final next = s.nextPayment;
    final split = [
      ('Общежитие', 18000, c.secondary),
      ('Проезд и связь', 4000, c.catTransport),
      ('Копилка · ноутбук', 5000, c.success),
      ('Дневной лимит', s.stipendAmount - 27000, c.accent),
    ];
    return Scaffold(
      appBar: const BackBar('Доходы'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SCard(
            color: c.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Следующая выплата',
                  style: St.caption.copyWith(color: c.onAccent),
                ),
                Text(
                  money(s.stipendAmount),
                  style: St.title.copyWith(color: c.onAccent),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: c.onAccent,
                    ),
                    const SizedBox(width: 6),
                    // Expanded: on a narrow phone the text wraps to a
                    // second line instead of overflowing.
                    Expanded(
                      child: Text(
                        '${next.day} ${monthsGen[next.month - 1]} · через ${s.daysLeft} ${plural(s.daysLeft, 'день', 'дня', 'дней')}',
                        style: St.label.copyWith(color: c.onAccent),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: Sp.s12),
          SCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: c.warning,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Условие повышенной стипендии',
                        style: St.bodyStrong.copyWith(color: c.text),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Нужен GPA от ${s.gpaForIncreased} · сейчас ${s.gpa}',
                  style: St.caption.copyWith(color: c.text2),
                ),
                const SizedBox(height: 10),
                Track(
                  value: s.gpa / 4,
                  color: s.gpa >= s.gpaForIncreased ? c.success : c.warning,
                ),
                const SizedBox(height: 8),
                Text(
                  'Подтяни рубежку по «Базам данных» — +0.1 к GPA',
                  style: St.caption.copyWith(color: c.warning),
                ),
              ],
            ),
          ),
          const SectionTitle('Распределение при зачислении'),
          const SizedBox(height: Sp.s8),
          SCard(
            child: Column(
              children: [
                for (final row in split)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: row.$3,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            row.$1,
                            style: St.body.copyWith(color: c.text),
                          ),
                        ),
                        Text(
                          money(row.$2),
                          style: St.bodyStrong.copyWith(color: c.text),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SectionTitle('История'),
          const SizedBox(height: Sp.s8),
          for (final i in s.incomes) ...[
            ListRow(
              icon: Icons.payments_outlined,
              iconColor: c.success,
              title: i.title,
              subtitle:
                  '${i.at.day} ${monthsGen[i.at.month - 1]} · ${money(i.amount, sign: true)}',
            ),
            const SizedBox(height: Sp.s8),
          ],
        ],
      ),
    );
  }
}

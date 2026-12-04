import 'dart:async';

import 'package:flutter/cupertino.dart';

import '../home_icon_order.dart';

class HomeDateTile extends StatefulWidget {
  const HomeDateTile({super.key, required this.kind, this.onTap});

  final HomeWidgetKind kind;
  final VoidCallback? onTap;

  @override
  State<HomeDateTile> createState() => _HomeDateTileState();
}

class _HomeDateTileState extends State<HomeDateTile> {
  static const _weekdays = [
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
    'Domingo',
  ];
  static const _months = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scheduleRefresh();
  }

  void _scheduleRefresh() {
    final untilMinute = 60000 - (_now.second * 1000 + _now.millisecond);
    _timer = Timer(Duration(milliseconds: untilMinute), () {
      setState(() => _now = DateTime.now());
      _scheduleRefresh();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clock = widget.kind == HomeWidgetKind.clock;
    final hour =
        '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}';
    final weekday = _weekdays[_now.weekday - 1];
    final month = _months[_now.month - 1];
    final date = '${_now.day} de $month';
    final title = clock ? hour : '${_now.day}';
    final caption = clock ? date : weekday;
    final textColor = clock ? CupertinoColors.white : const Color(0xFF21212A);

    return Semantics(
      label: clock ? 'Relógio, $hour, $date' : 'Calendário, $weekday, $date',
      button: widget.onTap != null,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: clock
                  ? const [Color(0xFF292744), Color(0xFF10111B)]
                  : const [Color(0xFFFFF7F6), Color(0xFFFFFFFF)],
            ),
          ),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  clock ? weekday.toUpperCase() : month.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: clock
                        ? const Color(0xFFCEC8FE)
                        : const Color(0xFFB4213B),
                  ),
                ),
                Text(title,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 42,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    )),
                Text(caption, style: TextStyle(color: textColor, fontSize: 13)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

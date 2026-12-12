import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final _money = NumberFormat('#,##0');

String rs(Object? v) => 'Rs ${_money.format((v as num?) ?? 0)}';
num asNum(Object? v) => (v as num?) ?? 0;
String asStr(Object? v) => v == null ? '' : v.toString();
num parseNum(String t) => num.tryParse(t.replaceAll(',', '').trim()) ?? 0;

String nowStamp() => DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
String ymd(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
String todayYmd() => ymd(DateTime.now());

String showDate(Object? stamp) {
  final s = asStr(stamp);
  try {
    return DateFormat('dd-MM-yyyy hh:mm a').format(DateTime.parse(s));
  } catch (_) {
    return s;
  }
}

String showDay(DateTime d) => DateFormat('dd-MM-yyyy').format(d);

/// Removes the trailing ".0" from whole numbers for text fields.
String numText(Object? v) {
  final n = asNum(v);
  return n == n.roundToDouble() ? n.round().toString() : n.toString();
}

Widget input(
  TextEditingController c,
  String label, {
  bool number = false,
  int lines = 1,
  bool autofocus = false,
  String? hint,
  ValueChanged<String>? onChanged,
  ValueChanged<String>? onSubmitted,
  Widget? suffix,
  FocusNode? focusNode,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: TextField(
      controller: c,
      focusNode: focusNode,
      autofocus: autofocus,
      maxLines: lines,
      keyboardType: number ? TextInputType.number : null,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: suffix,
      ),
    ),
  );
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> confirm(BuildContext context, String title, String msg,
    {String yes = 'Haan'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(msg),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false), child: const Text('Nahi')),
        FilledButton(
            onPressed: () => Navigator.pop(c, true), child: Text(yes)),
      ],
    ),
  );
  return r ?? false;
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.text, this.color, {super.key});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey)),
        ),
      );
}

/// A small label/value line used on detail screens.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              width: 130,
              child: Text(label, style: const TextStyle(color: Colors.grey))),
          Expanded(
            child: Text(value,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          ),
        ],
      ),
    );
  }
}

/// Keeps forms readable on wide Windows screens.
class FormWidth extends StatelessWidget {
  const FormWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: child,
        ),
      );
}

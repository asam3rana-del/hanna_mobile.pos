import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'db.dart';
import 'utils.dart';

const _small = pw.TextStyle(fontSize: 8);
const _normal = pw.TextStyle(fontSize: 9);
final _bold = pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold);

pw.Widget _header(String title) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(AppSettings.shopName,
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            textAlign: pw.TextAlign.center),
        if (AppSettings.address.isNotEmpty)
          pw.Text(AppSettings.address,
              style: _small, textAlign: pw.TextAlign.center),
        if (AppSettings.phone.isNotEmpty)
          pw.Text('Ph: ${AppSettings.phone}', style: _small),
        pw.SizedBox(height: 4),
        pw.Text(title, style: _bold),
        pw.Divider(thickness: 0.5),
      ],
    );

pw.Widget _line(String a, String b, {bool bold = false}) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(children: [
        pw.Expanded(child: pw.Text(a, style: bold ? _bold : _normal)),
        pw.Text(b, style: bold ? _bold : _normal),
      ]),
    );

pw.Widget _footer() => pw.Column(children: [
      pw.Divider(thickness: 0.5),
      pw.Text(AppSettings.footer, style: _small, textAlign: pw.TextAlign.center),
      pw.Text('Software: Hanna Solutions', style: const pw.TextStyle(fontSize: 6)),
    ]);

Future<void> _print(String name, List<pw.Widget> body) async {
  final doc = pw.Document();
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.roll80,
    margin: const pw.EdgeInsets.all(8),
    build: (_) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: body,
    ),
  ));
  await Printing.layoutPdf(name: name, onLayout: (_) async => doc.save());
}

Future<void> printSaleReceipt(int saleId) async {
  final s = await AppDb.row('SELECT * FROM sales WHERE id=?', [saleId]);
  if (s == null) return;
  final items =
      await AppDb.query('SELECT * FROM sale_items WHERE sale_id=?', [saleId]);
  final total = asNum(s['total']);
  final paid = asNum(s['paid']);
  await _print('Bill-$saleId', [
    _header('SALE RECEIPT'),
    _line('Bill #$saleId', showDate(s['date'])),
    if (asStr(s['customer_name']).isNotEmpty)
      _line('Customer: ${asStr(s['customer_name'])}', asStr(s['customer_phone'])),
    pw.Divider(thickness: 0.5),
    for (final it in items) ...[
      _line(asStr(it['name']),
          rs(asNum(it['price']) * asNum(it['qty']))),
      if (asStr(it['imei']).isNotEmpty)
        pw.Text('IMEI: ${asStr(it['imei'])}', style: _small),
      if (asNum(it['qty']) > 1)
        pw.Text('${numText(it['qty'])} x ${rs(it['price'])}', style: _small),
      if (asNum(it['warranty_days']) > 0)
        pw.Text('Warranty: ${numText(it['warranty_days'])} din', style: _small),
      pw.SizedBox(height: 3),
    ],
    pw.Divider(thickness: 0.5),
    _line('Subtotal', rs(s['subtotal'])),
    if (asNum(s['discount']) > 0) _line('Discount', rs(s['discount'])),
    _line('TOTAL', rs(total), bold: true),
    _line('Wusool', rs(paid)),
    if (total - paid > 0) _line('Baqi', rs(total - paid), bold: true),
    _footer(),
  ]);
}

Future<void> printRepairSlip(int repairId) async {
  final r = await AppDb.row('SELECT * FROM repairs WHERE id=?', [repairId]);
  if (r == null) return;
  final delivered = r['status'] == 'delivered';
  final charge = delivered ? asNum(r['final_charge']) : asNum(r['estimate']);
  final advance = asNum(r['advance']);
  await _print('Repair-$repairId', [
    _header(delivered ? 'REPAIR DELIVERY' : 'REPAIR JOB SLIP'),
    _line('Job #$repairId', showDate(r['date'])),
    _line('Customer: ${asStr(r['customer_name'])}', asStr(r['customer_phone'])),
    pw.Divider(thickness: 0.5),
    _line('Device', asStr(r['device'])),
    if (asStr(r['imei']).isNotEmpty) _line('IMEI', asStr(r['imei'])),
    pw.Text('Masla: ${asStr(r['problem'])}', style: _normal),
    pw.Divider(thickness: 0.5),
    _line(delivered ? 'Charges' : 'Andaza charges', rs(charge), bold: true),
    _line('Advance', rs(advance)),
    _line('Baqi', rs(charge - advance), bold: true),
    if (!delivered)
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 4),
        child: pw.Text(
            'Yeh slip wapsi par saath laayen. 30 din tak na uthaya gaya mobile ki zimmedari dukaan par nahi.',
            style: _small),
      ),
    _footer(),
  ]);
}

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/utils/formatters.dart';
import '../data/db/app_database.dart';

class PdfInvoiceService {
  static Future<Uint8List> buildSaleInvoice({
    required Sale sale,
    required List<SaleItem> items,
    required ShopSetting settings,
    required PdfPageFormat format,
    pw.Font? regularFontOverride,
    pw.Font? boldFontOverride,
  }) async {
    final regularFont = regularFontOverride ??
        pw.Font.ttf(await rootBundle.load('assets/fonts/Vazirmatn-Regular.ttf'));
    final boldFont = boldFontOverride ??
        pw.Font.ttf(await rootBundle.load('assets/fonts/Vazirmatn-Bold.ttf'));

    pw.ImageProvider? logoImage;
    if (settings.logoPath.isNotEmpty) {
      final file = File(settings.logoPath);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        logoImage = pw.MemoryImage(bytes);
      }
    }

    final isA5 = format == PdfPageFormat.a5;
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(
        base: regularFont,
        bold: boldFont,
      ),
    );

    final grossTotal = items.fold<int>(
      0,
      (sum, item) => sum + ((item.quantity - item.returnedQty) * item.unitPrice),
    );

    doc.addPage(
      pw.Page(
        pageFormat: format,
        margin: pw.EdgeInsets.all(isA5 ? 18 : 28),
        textDirection: pw.TextDirection.rtl,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Header
              pw.Container(
                padding: pw.EdgeInsets.all(isA5 ? 10 : 14),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 1.2),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            settings.shopName,
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: isA5 ? 13 : 17,
                            ),
                          ),
                          if (settings.phone.isNotEmpty)
                            pw.Text(
                              'تلفن: ${toPersianDigits(settings.phone)}',
                              style: pw.TextStyle(fontSize: isA5 ? 8 : 10),
                            ),
                          if (settings.address.isNotEmpty)
                            pw.Text(
                              'آدرس: ${settings.address}',
                              style: pw.TextStyle(fontSize: isA5 ? 8 : 10),
                            ),
                        ],
                      ),
                    ),
                    if (logoImage != null)
                      pw.Container(
                        width: isA5 ? 40 : 54,
                        height: isA5 ? 40 : 54,
                        margin: const pw.EdgeInsets.only(right: 10),
                        child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                      ),
                  ],
                ),
              ),
              pw.SizedBox(height: isA5 ? 8 : 12),

              // Meta info
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'شماره فاکتور: ${sale.invoiceNumber}',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: isA5 ? 8.5 : 10.5,
                    ),
                  ),
                  pw.Text(
                    'تاریخ: ${formatJalaliDateTime(sale.createdAt)}',
                    style: pw.TextStyle(fontSize: isA5 ? 8.5 : 10.5),
                  ),
                ],
              ),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'مشتری: ${sale.customerName}',
                    style: pw.TextStyle(fontSize: isA5 ? 8.5 : 10.5),
                  ),
                  pw.Text(
                    'روش پرداخت: ${paymentMethodLabel(sale.paymentMethod)}',
                    style: pw.TextStyle(fontSize: isA5 ? 8.5 : 10.5),
                  ),
                ],
              ),
              pw.SizedBox(height: isA5 ? 8 : 12),

              // Items table
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.7),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2.2),
                  1: const pw.FlexColumnWidth(1.6),
                  2: const pw.FlexColumnWidth(1.0),
                  3: const pw.FlexColumnWidth(3.6),
                  4: const pw.FlexColumnWidth(0.7),
                },
                children: [
                  pw.TableRow(
                    decoration:
                        const pw.BoxDecoration(color: PdfColors.grey300),
                    children: [
                      _cell('جمع (تومان)', bold: true, isA5: isA5),
                      _cell('فی', bold: true, isA5: isA5),
                      _cell('تعداد', bold: true, isA5: isA5),
                      _cell('شرح کالا', bold: true, isA5: isA5),
                      _cell('ردیف', bold: true, isA5: isA5),
                    ],
                  ),
                  ...items.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final item = entry.value;
                    final netQty = item.quantity - item.returnedQty;
                    final lineTotal = netQty * item.unitPrice;
                    return pw.TableRow(
                      children: [
                        _cell(formatNumber(lineTotal), isA5: isA5),
                        _cell(formatNumber(item.unitPrice), isA5: isA5),
                        _cell(toPersianDigits(netQty), isA5: isA5),
                        _cell(item.productName, isA5: isA5),
                        _cell(toPersianDigits(idx), isA5: isA5),
                      ],
                    );
                  }),
                ],
              ),
              pw.SizedBox(height: isA5 ? 8 : 14),

              // Totals
              pw.Container(
                alignment: pw.Alignment.centerLeft,
                child: pw.Container(
                  width: isA5 ? 180 : 240,
                  padding: pw.EdgeInsets.all(isA5 ? 8 : 10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.black, width: 1),
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Column(
                    children: [
                      _summaryRow('جمع کل اقلام', formatToman(grossTotal), isA5),
                      if (sale.discount > 0)
                        _summaryRow(
                          'تخفیف',
                          formatToman(sale.discount),
                          isA5,
                        ),
                      pw.Divider(color: PdfColors.grey600),
                      _summaryRow(
                        'مبلغ قابل پرداخت',
                        formatToman(sale.totalAmount),
                        isA5,
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ),
              pw.Spacer(),
              pw.Center(
                child: pw.Text(
                  'صادر شده با اپلیکیشن حجره - Hojreh',
                  style: pw.TextStyle(
                    fontSize: isA5 ? 7 : 8.5,
                    color: PdfColors.grey700,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _cell(String text, {bool bold = false, required bool isA5}) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(
        horizontal: isA5 ? 4 : 6,
        vertical: isA5 ? 4 : 6,
      ),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: isA5 ? 7.5 : 9.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget _summaryRow(
    String label,
    String value,
    bool isA5, {
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: isA5 ? 8 : 10,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: isA5 ? 8 : 10,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

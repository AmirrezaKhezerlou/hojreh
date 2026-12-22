import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../core/utils/formatters.dart';
import '../data/db/app_database.dart';

class ExcelExportService {
  static final _moneyFormat = NumFormat.custom(formatCode: '#,##0');

  /// Export sales list to XLSX bytes (RTL sheet, Persian headers, real numeric amounts).
  static Uint8List exportSales(List<Sale> sales) {
    final excel = Excel.createExcel();
    const sheetName = 'فروش‌ها';
    final sheet = excel[sheetName];
    excel.setDefaultSheet(sheetName);
    excel.delete('Sheet1');
    sheet.isRTL = true;

    sheet.appendRow([
      TextCellValue('شماره فاکتور'),
      TextCellValue('تاریخ و ساعت'),
      TextCellValue('مشتری'),
      TextCellValue('روش پرداخت'),
      TextCellValue('تخفیف (تومان)'),
      TextCellValue('مبلغ کل (تومان)'),
      TextCellValue('سود (تومان)'),
    ]);

    for (var i = 0; i < sales.length; i++) {
      final s = sales[i];
      final rowIdx = i + 1;
      sheet.appendRow([
        TextCellValue(s.invoiceNumber),
        TextCellValue(formatJalaliDateTime(s.createdAt, persianDigits: false)),
        TextCellValue(s.customerName),
        TextCellValue(paymentMethodLabel(s.paymentMethod)),
        IntCellValue(s.discount),
        IntCellValue(s.totalAmount),
        IntCellValue(s.totalProfit),
      ]);
      for (final col in [4, 5, 6]) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: rowIdx))
            .cellStyle = CellStyle(numberFormat: _moneyFormat);
      }
    }

    final bytes = excel.encode();
    return Uint8List.fromList(bytes ?? []);
  }

  /// Export products list to XLSX bytes (barcodes kept as text).
  static Uint8List exportProducts(List<Product> products) {
    final excel = Excel.createExcel();
    const sheetName = 'کالاها';
    final sheet = excel[sheetName];
    excel.setDefaultSheet(sheetName);
    excel.delete('Sheet1');
    sheet.isRTL = true;

    sheet.appendRow([
      TextCellValue('نام کالا'),
      TextCellValue('کد کالا'),
      TextCellValue('بارکد'),
      TextCellValue('دسته‌بندی'),
      TextCellValue('واحد'),
      TextCellValue('قیمت خرید (تومان)'),
      TextCellValue('قیمت فروش (تومان)'),
      TextCellValue('موجودی'),
      TextCellValue('حداقل موجودی'),
    ]);

    for (var i = 0; i < products.length; i++) {
      final p = products[i];
      final rowIdx = i + 1;
      sheet.appendRow([
        TextCellValue(p.name),
        TextCellValue(p.code),
        TextCellValue(p.barcode),
        TextCellValue(p.category),
        TextCellValue(p.unit),
        IntCellValue(p.buyPrice),
        IntCellValue(p.sellPrice),
        IntCellValue(p.stock),
        IntCellValue(p.minStock),
      ]);
      for (final col in [5, 6]) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: rowIdx))
            .cellStyle = CellStyle(numberFormat: _moneyFormat);
      }
    }

    final bytes = excel.encode();
    return Uint8List.fromList(bytes ?? []);
  }

  /// Export returns list to XLSX bytes.
  static Uint8List exportReturns(List<Return> returnsList) {
    final excel = Excel.createExcel();
    const sheetName = 'مرجوعی‌ها';
    final sheet = excel[sheetName];
    excel.setDefaultSheet(sheetName);
    excel.delete('Sheet1');
    sheet.isRTL = true;

    sheet.appendRow([
      TextCellValue('نوع'),
      TextCellValue('شناسه فاکتور'),
      TextCellValue('تاریخ و ساعت'),
      TextCellValue('مبلغ برگشتی (تومان)'),
      TextCellValue('اثر روی سود (تومان)'),
    ]);

    for (var i = 0; i < returnsList.length; i++) {
      final r = returnsList[i];
      final rowIdx = i + 1;
      sheet.appendRow([
        TextCellValue(r.type == 'sale' ? 'مرجوعی فروش' : 'مرجوعی خرید'),
        IntCellValue(r.referenceId),
        TextCellValue(formatJalaliDateTime(r.createdAt, persianDigits: false)),
        IntCellValue(r.totalRefund),
        IntCellValue(r.profitAdjustment),
      ]);
      for (final col in [3, 4]) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: rowIdx))
            .cellStyle = CellStyle(numberFormat: _moneyFormat);
      }
    }

    final bytes = excel.encode();
    return Uint8List.fromList(bytes ?? []);
  }

  /// Export credit customers list to XLSX bytes.
  static Uint8List exportCreditCustomers(List<Customer> customers) {
    final excel = Excel.createExcel();
    const sheetName = 'نسیه';
    final sheet = excel[sheetName];
    excel.setDefaultSheet(sheetName);
    excel.delete('Sheet1');
    sheet.isRTL = true;

    sheet.appendRow([
      TextCellValue('نام مشتری'),
      TextCellValue('تلفن'),
      TextCellValue('مانده بدهی (تومان)'),
      TextCellValue('سقف اعتبار (تومان)'),
      TextCellValue('تاریخ سررسید'),
    ]);

    for (var i = 0; i < customers.length; i++) {
      final c = customers[i];
      final rowIdx = i + 1;
      sheet.appendRow([
        TextCellValue(c.name),
        TextCellValue(c.phone),
        IntCellValue(c.balance),
        IntCellValue(c.creditLimit),
        TextCellValue(
          c.dueDate != null
              ? formatJalaliDate(c.dueDate!, persianDigits: false)
              : '-',
        ),
      ]);
      for (final col in [2, 3]) {
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: rowIdx))
            .cellStyle = CellStyle(numberFormat: _moneyFormat);
      }
    }

    final bytes = excel.encode();
    return Uint8List.fromList(bytes ?? []);
  }
}

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hojreh/data/db/app_database.dart';
import 'package:hojreh/services/pdf_invoice_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('generates A4 and A5 PDFs with mixed Persian, digits, and English',
      () async {
    final regBytes = await File('assets/fonts/Vazirmatn-Regular.ttf').readAsBytes();
    final boldBytes = await File('assets/fonts/Vazirmatn-Bold.ttf').readAsBytes();
    final regFont = pw.Font.ttf(ByteData.sublistView(regBytes));
    final boldFont = pw.Font.ttf(ByteData.sublistView(boldBytes));

    final sale = Sale(
      id: 1,
      invoiceNumber: 'S-1001',
      customerName: 'مشتری نمونه - Ali',
      customerId: null,
      paymentMethod: 'card',
      discount: 10000,
      paidAmount: 240000,
      totalAmount: 240000,
      totalProfit: 50000,
      dueDate: null,
      createdAt: DateTime(2026, 12, 22, 14, 30),
    );

    final items = [
      SaleItem(
        id: 1,
        saleId: 1,
        productId: 1,
        productName: 'کابل USB-C مدل Pro 2.0',
        quantity: 2,
        unitPrice: 125000,
        unitCostAtSale: 95000,
        returnedQty: 0,
      ),
    ];

    final settings = ShopSetting(
      id: 1,
      shopName: 'فروشگاه حجره - Hojreh Shop',
      phone: '09123456789',
      address: 'تهران، خیابان ولیعصر، پلاک 123',
      logoPath: '',
      nextSaleNumber: 1002,
      nextPurchaseNumber: 1001,
    );

    final a4Bytes = await PdfInvoiceService.buildSaleInvoice(
      sale: sale,
      items: items,
      settings: settings,
      format: PdfPageFormat.a4,
      regularFontOverride: regFont,
      boldFontOverride: boldFont,
    );
    expect(a4Bytes, isNotEmpty);

    final a5Bytes = await PdfInvoiceService.buildSaleInvoice(
      sale: sale,
      items: items,
      settings: settings,
      format: PdfPageFormat.a5,
      regularFontOverride: regFont,
      boldFontOverride: boldFont,
    );
    expect(a5Bytes, isNotEmpty);
  });
}

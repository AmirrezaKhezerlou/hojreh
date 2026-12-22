import '../data/db/app_database.dart';

enum SalesSortField { date, amount, profit, customer }

class SalesQueryService {
  static List<Sale> filterAndSort({
    required List<Sale> sales,
    String query = '',
    String paymentFilter = 'all',
    DateTime? start,
    DateTime? end,
    SalesSortField sortField = SalesSortField.date,
    bool descending = true,
  }) {
    final q = query.trim().toLowerCase();

    final filtered = sales.where((s) {
      if (paymentFilter != 'all' && s.paymentMethod != paymentFilter) {
        return false;
      }
      if (start != null && s.createdAt.isBefore(start)) {
        return false;
      }
      if (end != null && s.createdAt.isAfter(end)) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchInvoice = s.invoiceNumber.toLowerCase().contains(q);
        final matchCustomer = s.customerName.toLowerCase().contains(q);
        if (!matchInvoice && !matchCustomer) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      int cmp;
      switch (sortField) {
        case SalesSortField.date:
          cmp = a.createdAt.compareTo(b.createdAt);
          break;
        case SalesSortField.amount:
          cmp = a.totalAmount.compareTo(b.totalAmount);
          break;
        case SalesSortField.profit:
          cmp = a.totalProfit.compareTo(b.totalProfit);
          break;
        case SalesSortField.customer:
          cmp = a.customerName.compareTo(b.customerName);
          break;
      }
      return descending ? -cmp : cmp;
    });

    return filtered;
  }
}

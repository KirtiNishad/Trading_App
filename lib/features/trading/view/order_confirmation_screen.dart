import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:trading_app/core/utils/formatters.dart';
import 'package:trading_app/data/model/order.dart';

class OrderConfirmationScreen extends StatelessWidget {
  final Order order;
  final int? remainingBalancePaise;

  const OrderConfirmationScreen({
    super.key,
    required this.order,
    this.remainingBalancePaise,
  });

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy ? Colors.green : Colors.red;
    final formattedTime = DateFormat('dd MMM yyyy, hh:mm:ss a').format(
      order.createdAt,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Confirmation'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: sideColor.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_circle,
                          color: sideColor,
                          size: 56,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Order Executed',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: sideColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '${order.side.name.toUpperCase()} • ${order.symbol}',
                          style: TextStyle(
                            color: sideColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _DetailRow(label: 'Order ID', value: order.id),
                              const Divider(height: 20),
                              _DetailRow(
                                label: 'Quantity',
                                value: '${order.quantity} shares',
                              ),
                              const Divider(height: 20),
                              _DetailRow(
                                label: 'Execution Price',
                                value: AppFormatters.formatPaise(
                                  order.executionPricePaise,
                                ),
                              ),
                              const Divider(height: 20),
                              _DetailRow(
                                label: 'Total Order Value',
                                value: AppFormatters.formatPaise(
                                  order.totalPaise,
                                ),
                                isHighlighted: true,
                              ),
                              if (remainingBalancePaise != null) ...[
                                const Divider(height: 20),
                                _DetailRow(
                                  label: 'Available Balance',
                                  value: AppFormatters.formatPaise(
                                    remainingBalancePaise!,
                                  ),
                                ),
                              ],
                              const Divider(height: 20),
                              _DetailRow(
                                label: 'Executed At',
                                value: formattedTime,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isHighlighted;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.grey),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: isHighlighted ? 16 : 14,
            ),
          ),
        ),
      ],
    );
  }
}

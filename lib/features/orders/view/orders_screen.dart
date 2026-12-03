import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:trading_app/core/utils/formatters.dart';
import 'package:trading_app/core/widgets/wallet_balance_chip.dart';
import 'package:trading_app/data/model/order.dart';
import 'package:trading_app/features/trading/bloc/trading_bloc.dart';
import 'package:trading_app/features/trading/bloc/trading_state.dart';
import 'package:trading_app/features/trading/view/trading_ticket_screen.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        centerTitle: false,
        actions: const [
          WalletBalanceChip(),
        ],
      ),
      body: BlocBuilder<TradingBloc, TradingState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            !listEquals(previous.orders, current.orders),
        builder: (context, state) {
          if ((state.status == TradingStatus.initial ||
                  state.status == TradingStatus.loading) &&
              state.orders.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.orders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 56,
                      color: Colors.grey.shade500,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'No orders placed yet',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Your executed buy and sell orders will appear here and persist across restarts.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            itemCount: state.orders.length,
            padding: const EdgeInsets.only(bottom: 24),
            separatorBuilder: (_, _) => const Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
            ),
            itemBuilder: (context, index) {
              final order = state.orders[index];
              return _OrderRow(order: order);
            },
          );
        },
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  final Order order;

  const _OrderRow({required this.order});

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy ? Colors.green : Colors.red;
    final timeLabel = DateFormat('dd MMM, hh:mm:ss a').format(order.createdAt);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TradingTicketScreen(symbol: order.symbol),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: sideColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    order.side.name.toUpperCase(),
                    style: TextStyle(
                      color: sideColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    order.symbol,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Text(
                  AppFormatters.formatPaise(order.totalPaise),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${order.quantity} shares @ ${AppFormatters.formatPaise(order.executionPricePaise)}',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  timeLabel,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

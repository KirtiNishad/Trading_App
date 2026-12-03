
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/utils/formatters.dart';
import 'package:trading_app/data/model/order.dart';
import 'package:trading_app/features/market/view_model/market_bloc.dart';
import 'package:trading_app/features/market/view_model/market_state.dart';
import 'package:trading_app/features/trading/bloc/trading_bloc.dart';
import 'package:trading_app/features/trading/bloc/trading_event.dart';
import 'package:trading_app/features/trading/bloc/trading_state.dart';
import 'package:trading_app/features/trading/view/order_confirmation_screen.dart';

class TradingTicketScreen extends StatefulWidget {
  final String symbol;

  const TradingTicketScreen({
    super.key,
    required this.symbol,
  });

  @override
  State<TradingTicketScreen> createState() =>
      _TradingTicketScreenState();
}

class _TradingTicketScreenState extends State<TradingTicketScreen> {
  final TextEditingController _quantityController =
  TextEditingController(text: '1');

  OrderSide _selectedSide = OrderSide.buy;

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  String _formatPrice(int? pricePaise) {
    if (pricePaise == null) return 'Loading...';

    return AppFormatters.formatPaise(pricePaise);
  }

  int get _quantity =>
      int.tryParse(_quantityController.text.trim()) ?? 0;

  String? _validateQuantityInput() {
    final raw = _quantityController.text.trim();
    if (raw.isEmpty) {
      return 'Enter a quantity.';
    }
    if (raw.contains('.') || raw.contains(',')) {
      return 'Enter a whole number (fractional quantities are not allowed).';
    }
    final parsed = int.tryParse(raw);
    if (parsed == null) {
      return 'Enter a valid whole number.';
    }
    if (parsed <= 0) {
      return 'Quantity must be greater than zero.';
    }
    return null;
  }

  void _submitOrder() {
    final quantityError = _validateQuantityInput();
    if (quantityError != null) {
      setState(() {});
      return;
    }

    final quantity = _quantity;

    if (_selectedSide == OrderSide.buy) {
      context.read<TradingBloc>().add(
        ExecuteBuyOrder(
          symbol: widget.symbol,
          quantity: quantity,
        ),
      );
    } else {
      context.read<TradingBloc>().add(
        ExecuteSellOrder(
          symbol: widget.symbol,
          quantity: quantity,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TradingBloc, TradingState>(
      listenWhen: (previous, current) {
        return previous.status != current.status &&
            (current.status == TradingStatus.success ||
                current.status == TradingStatus.failure);
      },
      listener: (context, state) {
        if (state.status == TradingStatus.success &&
            state.lastExecutedOrder != null) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => OrderConfirmationScreen(
                order: state.lastExecutedOrder!,
                remainingBalancePaise: state.wallet?.balancePaise,
              ),
            ),
          );
        }

        if (state.status == TradingStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.errorMessage ?? 'Unable to execute order.',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      builder: (context, tradingState) {
        return BlocSelector<MarketBloc, MarketState, int?>(
          selector: (marketState) => marketState.prices[widget.symbol],
          builder: (context, currentPrice) {
            final quantity = _quantity;

            final projectedValue = currentPrice == null
                ? null
                : currentPrice * quantity;

            final holdingIndex = tradingState.holdings.indexWhere(
                  (holding) => holding.symbol == widget.symbol,
            );

            final ownedQuantity = holdingIndex == -1
                ? 0
                : tradingState.holdings[holdingIndex].quantity;

            final balancePaise = tradingState.wallet?.balancePaise;

            String? validationMessage = _validateQuantityInput();

            if (validationMessage == null &&
                _selectedSide == OrderSide.sell &&
                quantity > ownedQuantity) {
              validationMessage = 'You only own $ownedQuantity shares.';
            } else if (validationMessage == null &&
                _selectedSide == OrderSide.buy &&
                currentPrice != null &&
                balancePaise != null &&
                (currentPrice * quantity) > balancePaise) {
              validationMessage = 'Insufficient wallet balance.';
            }
            final isSubmitting =
                tradingState.status == TradingStatus.submitting;

            final canSubmit = currentPrice != null &&
                currentPrice > 0 &&
                validationMessage == null &&
                !isSubmitting;

            return Scaffold(
              appBar: AppBar(
                title: Text('${widget.symbol} Trading'),
              ),
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Live market price
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.symbol,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _formatPrice(currentPrice),
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Live market price',
                              style: TextStyle(
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Buy / Sell selector
                    Text(
                      'Select Order Type',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),

                    SegmentedButton<OrderSide>(
                      segments: const [
                        ButtonSegment(
                          value: OrderSide.buy,
                          label: Text('BUY'),
                          icon: Icon(Icons.add_circle_outline),
                        ),
                        ButtonSegment(
                          value: OrderSide.sell,
                          label: Text('SELL'),
                          icon: Icon(Icons.remove_circle_outline),
                        ),
                      ],
                      selected: {_selectedSide},
                      onSelectionChanged: (selection) {
                        setState(() {
                          _selectedSide = selection.first;
                        });
                      },
                    ),

                    const SizedBox(height: 24),

                    // Quantity input
                    Text(
                      'Quantity',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),

                    TextField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        hintText: 'Enter quantity',
                        prefixIcon: const Icon(Icons.numbers),
                        errorText: validationMessage,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),

                    const SizedBox(height: 12),

                    if (_selectedSide == OrderSide.sell)
                      Text(
                        'Available quantity: $ownedQuantity shares',
                        style: const TextStyle(color: Colors.grey),
                      ),

                    const SizedBox(height: 24),

                    // Wallet information
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _infoRow(
                              'Available balance',
                              _formatPrice(
                                tradingState.wallet?.balancePaise,
                              ),
                            ),
                            const Divider(height: 24),
                            _infoRow(
                              'Quantity',
                              '$quantity shares',
                            ),
                            const Divider(height: 24),
                            _infoRow(
                              'Price per share',
                              _formatPrice(currentPrice),
                            ),
                            const Divider(height: 24),
                            _infoRow(
                              'Estimated order value',
                              _formatPrice(projectedValue),
                              isTotal: true,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Submit button
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedSide == OrderSide.buy
                              ? Colors.green
                              : Colors.red,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: canSubmit ? _submitOrder : null,
                        child: isSubmitting
                            ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                            : Text(
                          '${_selectedSide.name.toUpperCase()} '
                              '${widget.symbol}',
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'The final execution price is determined using '
                          'the latest available market price when you submit '
                          'the order.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _infoRow(
      String label,
      String value, {
        bool isTotal = false,
      }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: isTotal ? 16 : 14,
          ),
        ),
      ],
    );
  }
}

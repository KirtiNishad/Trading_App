import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/utils/formatters.dart';
import 'package:trading_app/features/trading/bloc/trading_bloc.dart';
import 'package:trading_app/features/trading/bloc/trading_state.dart';

/// Displays the user's current available cash balance from [TradingBloc].
class WalletBalanceChip extends StatelessWidget {
  const WalletBalanceChip({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<TradingBloc, TradingState, int?>(
      selector: (state) => state.wallet?.balancePaise,
      builder: (context, balancePaise) {
        if (balancePaise == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Cash ${AppFormatters.formatPaise(balancePaise)}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ),
        );
      },
    );
  }
}

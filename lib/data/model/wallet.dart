
import 'package:equatable/equatable.dart';

class Wallet extends Equatable {
  final int balancePaise;

  const Wallet({
    required this.balancePaise,
  });

  Wallet copyWith({
    int? balancePaise,
  }) {
    return Wallet(
      balancePaise: balancePaise ?? this.balancePaise,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'balancePaise': balancePaise,
    };
  }

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      balancePaise: json['balancePaise'] as int,
    );
  }

  @override
  List<Object?> get props => [balancePaise];
}

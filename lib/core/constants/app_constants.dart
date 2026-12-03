import 'package:trading_app/data/model/stock.dart';

class AppConstants {
  AppConstants._();

  static const List<Stock> stocks = [
    Stock(
      symbol: 'RELIANCE',
      companyName: 'Reliance Industries',
      initialPricePaise: 145000,
    ),
    Stock(
      symbol: 'TCS',
      companyName: 'Tata Consultancy Services',
      initialPricePaise: 350000,
    ),
    Stock(
      symbol: 'INFY',
      companyName: 'Infosys',
      initialPricePaise: 160000,
    ),
    Stock(
      symbol: 'HDFCBANK',
      companyName: 'HDFC Bank',
      initialPricePaise: 170000,
    ),
    Stock(
      symbol: 'ICICIBANK',
      companyName: 'ICICI Bank',
      initialPricePaise: 125000,
    ),
    Stock(
      symbol: 'SBIN',
      companyName: 'State Bank of India',
      initialPricePaise: 85000,
    ),
    Stock(
      symbol: 'ITC',
      companyName: 'ITC Limited',
      initialPricePaise: 42000,
    ),
    Stock(
      symbol: 'LT',
      companyName: 'Larsen & Toubro',
      initialPricePaise: 360000,
    ),
    Stock(
      symbol: 'BHARTIARTL',
      companyName: 'Bharti Airtel',
      initialPricePaise: 180000,
    ),
    Stock(
      symbol: 'AXISBANK',
      companyName: 'Axis Bank',
      initialPricePaise: 110000,
    ),
  ];
}
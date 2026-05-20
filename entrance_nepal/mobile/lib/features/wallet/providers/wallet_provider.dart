import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/wallet_model.dart';
import '../models/transaction_model.dart';
import '../repositories/wallet_repository.dart';

// Repository Provider
final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository();
});

// Wallet Balance Async Notifier
class WalletNotifier extends AsyncNotifier<WalletModel> {
  late final WalletRepository _repository;

  @override
  Future<WalletModel> build() async {
    _repository = ref.watch(walletRepositoryProvider);
    return _repository.getBalance();
  }

  Future<void> refreshWallet() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _repository.getBalance());
  }
}

final walletProvider = AsyncNotifierProvider<WalletNotifier, WalletModel>(() {
  return WalletNotifier();
});

// Paginated Transactions Future Provider
final transactionsProvider = FutureProvider.family<List<TransactionModel>, int>((ref, page) async {
  final repository = ref.watch(walletRepositoryProvider);
  return repository.getTransactions(page: page);
});

// Payment Initiate State Notifier (Status indicator for purchasing tests)
class BuyTestState {
  final bool isLoading;
  final String? errorMessage;
  final Map<String, dynamic>? paymentParams;

  BuyTestState({this.isLoading = false, this.errorMessage, this.paymentParams});
}

class BuyTestNotifier extends StateNotifier<BuyTestState> {
  final WalletRepository _repository;

  BuyTestNotifier(this._repository) : super(BuyTestState());

  Future<Map<String, dynamic>?> initiate(String bundleType) async {
    state = BuyTestState(isLoading: true);
    try {
      final params = await _repository.initiatePayment(bundleType);
      state = BuyTestState(isLoading: false, paymentParams: params);
      return params;
    } catch (e) {
      state = BuyTestState(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<void> confirmPayment(String base64Data) async {
    state = BuyTestState(isLoading: true);
    try {
      await _repository.confirmPaymentCallback(base64Data);
      state = BuyTestState(isLoading: false);
    } catch (e) {
      state = BuyTestState(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> reportFailure(String transactionUuid) async {
    await _repository.failPayment(transactionUuid);
  }
}

final buyTestProvider = StateNotifierProvider<BuyTestNotifier, BuyTestState>((ref) {
  final repository = ref.watch(walletRepositoryProvider);
  return BuyTestNotifier(repository);
});

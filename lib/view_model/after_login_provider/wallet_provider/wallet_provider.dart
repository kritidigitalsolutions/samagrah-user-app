import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:samagrah/model/response/wallet_res/offers_res_model.dart';
import 'package:samagrah/model/response/wallet_res/wallet_res_model.dart';
import 'package:samagrah/repo/wallet_repo.dart';

final walletRepoProvider = Provider((ref) => WalletRepo());

final offerProvider = FutureProvider<OffersResModel>((ref) async {
  final repo = ref.read(walletRepoProvider);
  return repo.getOffers();
});

final walletProvider = FutureProvider<WalletResModel>((ref) async {
  final repo = ref.read(walletRepoProvider);
  return repo.getWallet(page: 1, limit: 20);
});

// ======================= Wallet Transactions Pagination =====================

class WalletTransactionsState {
  final Wallet? wallet;
  final List<Transaction> transactions;
  final Pagination? pagination;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int currentPage;
  final int totalPages;

  const WalletTransactionsState({
    this.wallet,
    this.transactions = const [],
    this.pagination,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.currentPage = 1,
    this.totalPages = 1,
  });

  bool get hasMore =>
      pagination != null
          ? (pagination!.currentPage ?? 1) < (pagination!.totalPages ?? 1)
          : (currentPage < totalPages);

  WalletTransactionsState copyWith({
    Wallet? wallet,
    List<Transaction>? transactions,
    Pagination? pagination,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    int? currentPage,
    int? totalPages,
  }) => WalletTransactionsState(
    wallet: wallet ?? this.wallet,
    transactions: transactions ?? this.transactions,
    pagination: pagination ?? this.pagination,
    isLoading: isLoading ?? this.isLoading,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    error: error,
    currentPage: currentPage ?? this.currentPage,
    totalPages: totalPages ?? this.totalPages,
  );
}

class WalletTransactionsNotifier extends StateNotifier<WalletTransactionsState> {
  final WalletRepo _repo;
  static const int _limit = 20;

  WalletTransactionsNotifier(this._repo) : super(const WalletTransactionsState()) {
    fetchInitial();
  }

  Future<void> fetchInitial() async {
    state = state.copyWith(isLoading: true, error: null, currentPage: 1);
    try {
      final res = await _repo.getWallet(page: 1, limit: _limit);
      final txList = res.data?.transactions ?? [];
      final pagination = res.data?.pagination;
      state = state.copyWith(
        isLoading: false,
        wallet: res.data?.wallet,
        transactions: txList,
        pagination: pagination,
        currentPage: pagination?.currentPage ?? 1,
        totalPages: pagination?.totalPages ?? 1,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final nextPage = state.currentPage + 1;
    state = state.copyWith(isLoadingMore: true);
    try {
      final res = await _repo.getWallet(page: nextPage, limit: _limit);
      final incoming = res.data?.transactions ?? [];
      final pagination = res.data?.pagination;

      // Prevent duplicate transactions
      final existingIds = state.transactions
          .map((t) => t.id)
          .where((id) => id != null && id.isNotEmpty)
          .toSet();
      final deduplicated = incoming
          .where((t) => t.id == null || !existingIds.contains(t.id))
          .toList();

      final merged = [...state.transactions, ...deduplicated];
      state = state.copyWith(
        isLoadingMore: false,
        wallet: res.data?.wallet ?? state.wallet,
        transactions: merged,
        pagination: pagination,
        currentPage: pagination?.currentPage ?? nextPage,
        totalPages: pagination?.totalPages ?? state.totalPages,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }

  Future<void> refresh() async => fetchInitial();
}

final walletTransactionsProvider =
    StateNotifierProvider<WalletTransactionsNotifier, WalletTransactionsState>((ref) {
  final repo = ref.read(walletRepoProvider);
  return WalletTransactionsNotifier(repo);
});

// ====================================================================

final addMoneyLoadingProvider = StateProvider<bool>((ref) => false);
final selectedAmountProvider = StateProvider<int?>((ref) => null);

// ======================= wallet yop up =====================

final razorpayProvider = Provider<RazorpayService>((ref) {
  return RazorpayService(ref);
});

class RazorpayService {
  final Ref ref;
  late Razorpay _razorpay;
  int amount = 0;

  RazorpayService(this.ref) {
    _razorpay = Razorpay();

    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);

    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);

    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  Future<bool> openCheckout(int amount) async {
    try {
      final repo = ref.read(walletRepoProvider);

      this.amount = amount;

      final order = await repo.createWalletOrder(amount);

      final options = {
        "key": "rzp_test_ScAfkfdSrrcuVo",
        "amount": amount * 100,
        "name": "Samagran",
        "description": "Wallet Topup",
        "order_id": order["data"]["razorpayOrder"]["id"],
        "prefill": {"contact": "9999999999", "email": "test@gmail.com"},
      };

      _razorpay.open(options);
      return true;
    } catch (e) {
      debugPrint("RAZORPAY ERROR => $e");
      return false;
    }
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    try {
      final repo = ref.read(walletRepoProvider);

      final success = await repo.verifyWalletPayment(
        razorpayOrderId: response.orderId ?? "",
        razorpayPaymentId: response.paymentId ?? "",
        razorpaySignature: response.signature ?? "",
        amount: amount,
      );

      if (success) {
        ref.invalidate(walletProvider);
        ref.read(walletTransactionsProvider.notifier).refresh();
        debugPrint("Wallet credited successfully");
      }
    } catch (e) {
      debugPrint("VERIFY ERROR => $e");
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    debugPrint("PAYMENT FAILED => ${response.message}");
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint("EXTERNAL WALLET => ${response.walletName}");
  }

  void dispose() {
    _razorpay.clear();
  }
}

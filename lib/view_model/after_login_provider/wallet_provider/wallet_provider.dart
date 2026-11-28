import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:samagrah/model/response/wallet_res/offers_res_model.dart';
import 'package:samagrah/model/response/wallet_res/wallet_res_model.dart';
import 'package:samagrah/repo/wallet_repo.dart';
import 'package:samagrah/utils/localStogare_service/auth_localStorage_service.dart';

final walletRepoProvider = Provider((ref) => WalletRepo());

final offerProvider = FutureProvider<OffersResModel>((ref) async {
  final repo = ref.read(walletRepoProvider);
  return repo.getOffers();
});

final walletProvider = FutureProvider<WalletResModel>((ref) async {
  final repo = ref.read(walletRepoProvider);
  return repo.getWallet();
});

// ============================================================== ======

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
      final data = order["data"] as Map<String, dynamic>? ?? {};
      final String razorpayKey = (data["keyId"] ?? order["keyId"] ?? "")
          .toString()
          .trim();

      if (razorpayKey.isEmpty) {
        debugPrint("RAZORPAY ERROR => keyId missing in server response");
        return false;
      }

      final razorpayOrder =
          data["razorpayOrder"] as Map<String, dynamic>? ?? {};

      final user = await AuthLocalstorageService.getUser();
      final userPhone = (user?["phone"] ?? "").toString().trim();
      final userEmail = (user?["email"] ?? "").toString().trim();
      final userName = (user?["name"] ?? "").toString().trim();

      final options = {
        "key": razorpayKey,
        "amount": razorpayOrder["amount"] ?? (amount * 100),
        "currency": data["currency"] ?? razorpayOrder["currency"] ?? "INR",
        "name": "Samagran",
        "description": "Wallet Topup",
        "order_id": razorpayOrder["id"],
        "prefill": {
          if (userPhone.isNotEmpty) "contact": userPhone,
          if (userEmail.isNotEmpty) "email": userEmail,
          if (userName.isNotEmpty) "name": userName,
        },
        "theme": {"color": "#CA1F48"},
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

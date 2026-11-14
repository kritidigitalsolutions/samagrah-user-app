import 'package:samagrah/data/network/network_api_service.dart';
import 'package:samagrah/model/response/kit_response/default_kit_res_model.dart';
import 'package:samagrah/res/app_urls.dart';
import 'package:samagrah/utils/localStogare_service/auth_localStorage_service.dart';
import 'package:samagrah/utils/localStogare_service/location_storage.dart';

class CustomizeKitRepo {
  final _api = NetworkApiService();

  // //  // Default  kit

  Future<DefaultKitResModel> defaultKit({
    int page = 1,
    int limit = 20,
    bool? all,
  }) async {
    try {
      final token = await AuthLocalstorageService.getToken() ?? '';
      _api.setToken(token);
      final city = await LocationStorage.getCity() ?? '';

      final queryParams = <String>[
        if (city.isNotEmpty) 'city=$city',
        if (all == true) 'all=true' else ...[
          'page=$page',
          'limit=$limit',
        ],
      ].join('&');

      final url = queryParams.isEmpty
          ? AppUrls.defaultKit
          : '${AppUrls.defaultKit}?$queryParams';

      final res = await _api.getApi(url);
      return DefaultKitResModel.fromJson(res);
    } catch (e) {
      rethrow;
    }
  }
}

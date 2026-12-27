import 'package:get/get.dart';
import '../../services/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../models/address_model.dart';

class AddressRepository {
  final ApiClient _api = Get.find<ApiClient>();

  Future<List<AddressModel>> getAddresses() async {
    final response = await _api.get(ApiConstants.addresses);
    if (response.statusCode == 304) return [];
    final data = response.data;
    if (data is! Map) return [];
    return (data['data'] as List?)?.map((e) => AddressModel.fromJson(e)).toList() ?? [];
  }

  Future<AddressModel> addAddress(Map<String, dynamic> data) async {
    final response = await _api.post(ApiConstants.addresses, data: data);
    return AddressModel.fromJson(response.data['data']);
  }

  Future<AddressModel> updateAddress(String id, Map<String, dynamic> data) async {
    final response = await _api.put('${ApiConstants.addresses}/$id', data: data);
    return AddressModel.fromJson(response.data['data']);
  }

  Future<void> deleteAddress(String id) async {
    await _api.delete('${ApiConstants.addresses}/$id');
  }

  Future<void> setDefault(String id) async {
    await _api.put('${ApiConstants.addresses}/$id/default');
  }
}

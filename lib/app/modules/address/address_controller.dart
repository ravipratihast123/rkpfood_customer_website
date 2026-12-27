import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../data/models/address_model.dart';
import '../../data/repositories/address_repository.dart';

class AddressController extends GetxController {
  final AddressRepository _repo = AddressRepository();

  final RxList<AddressModel> addresses = <AddressModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isSaving = false.obs;

  final formKey = GlobalKey<FormState>();
  final fullNameC = TextEditingController();
  final phoneC = TextEditingController();
  final addressLine1C = TextEditingController();
  final addressLine2C = TextEditingController();
  final cityC = TextEditingController();
  final stateC = TextEditingController();
  final pincodeC = TextEditingController();
  final RxString selectedType = 'home'.obs;
  final RxBool isDefault = false.obs;

  Rx<AddressModel?> editingAddress = Rx<AddressModel?>(null);

  @override
  void onInit() {
    super.onInit();
    loadAddresses();
  }

  Future<void> loadAddresses() async {
    isLoading.value = true;
    try {
      addresses.value = await _repo.getAddresses();
    } catch (_) {} finally {
      isLoading.value = false;
    }
  }

  void resetForm() {
    editingAddress.value = null;
    fullNameC.clear();
    phoneC.clear();
    addressLine1C.clear();
    addressLine2C.clear();
    cityC.clear();
    stateC.clear();
    pincodeC.clear();
    selectedType.value = 'home';
    isDefault.value = false;
  }

  void populateForm(AddressModel address) {
    editingAddress.value = address;
    fullNameC.text = address.fullName ?? '';
    phoneC.text = address.phone ?? '';
    addressLine1C.text = address.addressLine1 ?? '';
    addressLine2C.text = address.addressLine2 ?? '';
    cityC.text = address.city ?? '';
    stateC.text = address.state ?? '';
    pincodeC.text = address.pincode ?? '';
    selectedType.value = address.type ?? 'home';
    isDefault.value = address.isDefault;
  }

  Map<String, dynamic> _formData() => {
        'fullName': fullNameC.text.trim(),
        'phone': phoneC.text.trim(),
        'addressLine1': addressLine1C.text.trim(),
        'addressLine2': addressLine2C.text.trim(),
        'city': cityC.text.trim(),
        'state': stateC.text.trim(),
        'pincode': pincodeC.text.trim(),
        'type': selectedType.value,
        'isDefault': isDefault.value,
      };

  Future<void> saveAddress() async {
    if (!formKey.currentState!.validate()) return;
    isSaving.value = true;
    try {
      if (editingAddress.value != null) {
        await _repo.updateAddress(editingAddress.value!.id!, _formData());
        Get.snackbar('Updated', 'Address updated successfully',
            snackPosition: SnackPosition.BOTTOM);
      } else {
        await _repo.addAddress(_formData());
        Get.snackbar('Added', 'Address added successfully',
            snackPosition: SnackPosition.BOTTOM);
      }
      resetForm();
      await loadAddresses();
      Get.back();
    } catch (e) {
      Get.snackbar('Error', 'Failed to save address',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> deleteAddress(String id) async {
    try {
      await _repo.deleteAddress(id);
      addresses.removeWhere((a) => a.id == id);
      Get.snackbar('Deleted', 'Address deleted',
          snackPosition: SnackPosition.BOTTOM);
    } catch (_) {}
  }

  Future<void> setDefault(String id) async {
    try {
      await _repo.setDefault(id);
      await loadAddresses();
    } catch (_) {}
  }

  @override
  void onClose() {
    fullNameC.dispose();
    phoneC.dispose();
    addressLine1C.dispose();
    addressLine2C.dispose();
    cityC.dispose();
    stateC.dispose();
    pincodeC.dispose();
    super.onClose();
  }
}

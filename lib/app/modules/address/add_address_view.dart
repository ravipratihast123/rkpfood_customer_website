import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'address_controller.dart';
import '../../theme/app_colors.dart';

class AddAddressView extends GetView<AddressController> {
  const AddAddressView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Obx(() => Text(
            controller.editingAddress.value != null
                ? 'Edit Address'
                : 'Add Address')),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: controller.formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: controller.fullNameC,
                decoration: const InputDecoration(
                    labelText: 'Full Name', prefixIcon: Icon(Icons.person)),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.phoneC,
                decoration: const InputDecoration(
                    labelText: 'Phone Number', prefixIcon: Icon(Icons.phone)),
                keyboardType: TextInputType.phone,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Phone is required';
                  if (v.trim().length != 10) return 'Enter valid 10-digit phone';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.addressLine1C,
                decoration: const InputDecoration(
                    labelText: 'Address Line 1',
                    prefixIcon: Icon(Icons.location_on)),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Address is required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.addressLine2C,
                decoration: const InputDecoration(
                    labelText: 'Address Line 2 (Optional)',
                    prefixIcon: Icon(Icons.location_on_outlined)),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: controller.cityC,
                    decoration: const InputDecoration(labelText: 'City'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'City is required'
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: controller.stateC,
                    decoration: const InputDecoration(labelText: 'State'),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'State is required'
                        : null,
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller.pincodeC,
                decoration: const InputDecoration(
                    labelText: 'Pincode', prefixIcon: Icon(Icons.pin_drop)),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Pincode is required';
                  if (v.trim().length != 6) return 'Enter valid 6-digit pincode';
                  return null;
                },
              ),
              const SizedBox(height: 20),
              const Text('Address Type',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Obx(() => Row(
                    children: ['home', 'work', 'other'].map((type) {
                      final selected = controller.selectedType.value == type;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(type.capitalize!),
                          selected: selected,
                          onSelected: (_) =>
                              controller.selectedType.value = type,
                          selectedColor: AppColors.primary.withValues(alpha: 0.15),
                          labelStyle: TextStyle(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textSecondary),
                        ),
                      );
                    }).toList(),
                  )),
              const SizedBox(height: 16),
              Obx(() => SwitchListTile(
                    title: const Text('Set as Default Address'),
                    value: controller.isDefault.value,
                    onChanged: (v) => controller.isDefault.value = v,
                    contentPadding: EdgeInsets.zero,
                  )),
              const SizedBox(height: 24),
              Obx(() => SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: controller.isSaving.value
                          ? null
                          : controller.saveAddress,
                      child: controller.isSaving.value
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Text(controller.editingAddress.value != null
                              ? 'Update Address'
                              : 'Save Address'),
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

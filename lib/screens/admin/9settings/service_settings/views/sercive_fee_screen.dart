import 'package:turf/screens/admin/9settings/service_settings/controllers/service_setting_handler.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ServiceFeeScreen extends StatelessWidget {
  final ServiceFeeController controller = Get.put(ServiceFeeController());

  final List<String> feeTypes = ['Percentage (%)', 'FIX (INR)'];

  ServiceFeeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Service Fee Module")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Obx(() {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Fee Type is ${controller.dropdownValue.value}",
                  style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : null,
                      fontSize: 16)),
              DropdownButton<String>(
                value: controller.dropdownValue.value,
                items: feeTypes.map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value,
                        style: TextStyle(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? Colors.white
                                    : null,
                            fontSize: 16)),
                  );
                }).toList(),
                onChanged: controller.updateDropdown,
              ),
              const SizedBox(height: 16),
              TextField(
                decoration: InputDecoration(
                  labelText:
                      controller.isPercent.value ? "Fee (%)" : "Fee (INR)",
                  border: const OutlineInputBorder(),
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: controller.updateFeeValue,
                style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : null,
                    fontSize: 16),
              ),
              const SizedBox(height: 24),
              Center(
                child: GradientButton(
                  onPressed: controller.saveServiceFee,
                  widget: const Text("Save"),
                ),
              )
            ],
          );
        }),
      ),
    );
  }
}

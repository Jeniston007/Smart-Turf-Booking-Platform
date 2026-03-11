import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/tournament_for_user/registeration/controllers_for_register/register_player_controller.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PlayerUpdateScreen extends StatelessWidget {
  final String tournamentId;
  final String teamId;
  final String playerId;
  final List<String> playerNames;

  const PlayerUpdateScreen({
    super.key,
    required this.tournamentId,
    required this.teamId,
    required this.playerId,
    required this.playerNames,
  });

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PlayerUpdateController>(
      init: PlayerUpdateController(
        tournamentId: tournamentId,
        teamId: teamId,
        playerId: playerId,
      ),
      builder: (controller) {
        return Obx(() {
          if (controller.isLoading.value) {
            return const Scaffold(
              body: Center(child: LoadingProgressIndicator()),
            );
          }

          return Stack(
            children: [
              Container(
                decoration: BoxDecoration(gradient: scaffoldGradient(context)),
              ),
              Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(
                    backgroundColor: Colors.transparent,
                    leading: BackButtonWidget(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    title: const Text("Update Player")),
                body: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildUserSearchField(context, controller),
                        _buildTextField(
                            context, controller.ageController, "Age",
                            keyboardType: TextInputType.number),
                        DropdownButtonFormField<String>(
                          initialValue: controller.genderController.text.isNotEmpty
                              ? controller.genderController.text
                              : null,
                          style: CustomTextStyle.bodyMedium(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          decoration: InputDecoration(
                            labelText: "Gender",
                            labelStyle: CustomTextStyle.bodyMedium(context)
                                .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.secondary,
                                    fontWeight: FontWeight.bold),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6),
                              borderSide: BorderSide(
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                            ),
                          ),
                          items: ["Male", "Female", "Other"].map((String item) {
                            return DropdownMenuItem<String>(
                              value: item,
                              child: Text(item),
                            );
                          }).toList(),
                          onChanged: (value) {
                            controller.genderController.text = value!;
                            controller.update();
                          },
                        ),
                        _buildTextField(
                            context, controller.roleController, "Role in Team"),
                        _buildTextField(
                            context, controller.weightController, "Weight",
                            keyboardType: TextInputType.number),
                        _buildTextField(context, controller.numberController,
                            "Jersey Number",
                            keyboardType: TextInputType.number),
                        _buildTextField(
                            context, controller.phoneController, "Phone Number",
                            keyboardType: TextInputType.phone),
                        const SizedBox(height: 20),
                        GradientButton(
                          onPressed: () {
                            controller.updatePlayer(context);
                          },
                          widget: const Text("Update Player"),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        });
      },
    );
  }
}

/// **User Search Field**
Widget _buildUserSearchField(
    BuildContext context, PlayerUpdateController controller) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text("Select Player",
          style: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          )),
      const SizedBox(height: 5),
      TextField(
        style: CustomTextStyle.bodyMedium(context).copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
        decoration: InputDecoration(
          hintStyle: CustomTextStyle.bodyMedium(context).copyWith(
              color: Theme.of(context).colorScheme.secondary,
              fontWeight: FontWeight.bold),
          hintText: "Search by name or email",
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ),
        controller: controller.nameController,
        onChanged: (query) => controller.filterUsers(query),
      ),
      const SizedBox(height: 10),

      // **Container to show filtered users**
      if (controller.filteredUsersList.isNotEmpty)
        Container(
          height: 300,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(8),
          ),
          child: ListView.builder(
            itemCount: controller.filteredUsersList.length,
            itemBuilder: (context, index) {
              var user = controller.filteredUsersList[index];
              return ListTile(
                title: Text(user['name']!),
                subtitle: Text(user['email']!),
                onTap: () {
                  controller.selectPlayer(user); // Update name field
                },
              );
            },
          ),
        ),
    ],
  );
}

Widget _buildTextField(
    BuildContext context, TextEditingController controller, String label,
    {TextInputType keyboardType = TextInputType.text}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8.0),
    child: TextField(
      controller: controller,
      style: CustomTextStyle.bodyMedium(Get.context!).copyWith(
        color: Theme.of(Get.context!).colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: CustomTextStyle.bodyMedium(context).copyWith(
            color: Theme.of(context).colorScheme.secondary,
            fontWeight: FontWeight.bold),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.secondary,
          ),
        ),
      ),
      keyboardType: keyboardType,
    ),
  );
}

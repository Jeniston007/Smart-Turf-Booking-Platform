import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/tournament_for_user/registeration/controllers_for_register/register_team_controller.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class TeamRegistrationScreen extends StatelessWidget {
  final String tournamentId;
  final String teamId;

  const TeamRegistrationScreen({
    super.key,
    required this.tournamentId,
    required this.teamId,
  });

  @override
  Widget build(BuildContext context) {
    final inputTextStyle = CustomTextStyle.bodyMedium(context).copyWith(
      color: Theme.of(context).colorScheme.onSurface,
    );
    return GetBuilder<TeamController>(
      init: TeamController(tournamentId, teamId, context),
      builder: (controller) {
        return Scaffold(
          bottomNavigationBar: Container(
            height: 70,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  width: 1.5,
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Price : ₹ ${controller.amount}",
                    style: CustomTextStyle.labelLarge(context).copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold),
                  ),
                  GestureDetector(
                    onTap: () {
                      controller.initiatePayment();
                    },
                    child: Container(
                      height: 30,
                      width: 99,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(255, 100, 29, 175),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        "Book Player",
                        style: CustomTextStyle.labelLarge(context).copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          appBar: AppBar(
            title: const Text("Update Team Details"),
            leading: const BackButtonWidget(),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: controller.isLoading
                ? const Center(child: LoadingProgressIndicator())
                : Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Column(
                      spacing: 20,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Team Name Input
                        Text(
                          "Team Name",
                          style: CustomTextStyle.labelLarge(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(
                          height: 50,
                          width: double.infinity,
                          child: TextField(
                            controller: controller.teamNameController,
                            style: inputTextStyle,
                            decoration: InputDecoration(
                              fillColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              filled: true,
                              hintText: "Team Name",
                              labelStyle:
                                  CustomTextStyle.labelLarge(context).copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainer,
                              ),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18)),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                ),
                              ),
                            ),
                            onChanged: (value) => controller.teamName = value,
                          ),
                        ),

                        Text(
                          "Team From",
                          style: CustomTextStyle.labelLarge(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(
                          height: 50,
                          width: double.infinity,
                          child: TextField(
                            controller: controller.teamFromController,
                            style: inputTextStyle,
                            decoration: InputDecoration(
                              fillColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              filled: true,
                              hintText: "Team From",
                              labelStyle:
                                  CustomTextStyle.labelLarge(context).copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainer,
                              ),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18)),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                ),
                              ),
                            ),
                            onChanged: (value) => controller.teamFrom = value,
                          ),
                        ),
                        // TextField(
                        //   style: inputTextStyle,
                        //   decoration:
                        //       const InputDecoration(labelText: "Team From"),
                        //   controller: controller.teamFromController,
                        //   onChanged: (value) => controller.teamFrom = value,
                        // ),

                        Text(
                          "Contact Number",
                          style: CustomTextStyle.labelLarge(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        // Contact Number Input
                        SizedBox(
                          height: 50,
                          width: double.infinity,
                          child: TextField(
                            controller: controller.phoneNumberController,
                            style: inputTextStyle,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration: InputDecoration(
                              fillColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              filled: true,
                              hintText: "Contact Number",
                              labelStyle:
                                  CustomTextStyle.labelLarge(context).copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainer,
                              ),
                              errorText: controller.isPhoneNumberValid
                                  ? null
                                  : "Enter a valid 10-digit number",
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18)),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              controller.validatePhoneNumber(value);
                              controller.contactNumber = value;
                            },
                          ),
                        ),
                        // TextField(
                        //   style: inputTextStyle,
                        //   decoration: InputDecoration(
                        //     labelText: "Contact Number",
                        //     errorText: controller.isPhoneNumberValid
                        //         ? null
                        //         : "Enter a valid 10-digit number",
                        //   ),
                        //   controller: controller.phoneNumberController,
                        //   keyboardType: TextInputType.number,
                        //   inputFormatters: [
                        //     FilteringTextInputFormatter.digitsOnly
                        //   ], // Only numbers allowed
                        //   onChanged: (value) {
                        //     controller.validatePhoneNumber(value);
                        //     controller.contactNumber = value;
                        //   },
                        // ),

                        // Captain Selection Input (Searchable)
                        Text(
                          "Search Captain by Name or Email",
                          style: CustomTextStyle.labelLarge(context).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(
                          height: 50,
                          width: double.infinity,
                          child: TextField(
                            controller: controller.captainController,
                            style: inputTextStyle,
                            decoration: InputDecoration(
                              fillColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainer,
                              filled: true,
                              hintText: "Search Captain by Name or Email",
                              labelStyle:
                                  CustomTextStyle.labelLarge(context).copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainer,
                              ),
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: controller.selectedCaptain != null
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed:
                                          controller.clearCaptainSelection,
                                    )
                                  : null,
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18)),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                ),
                              ),
                            ),
                            onChanged: controller.filterUsers,
                            onTap: () => controller.showUserList = true,
                          ),
                        ),
                        // TextField(
                        //   style: inputTextStyle,
                        //   decoration: InputDecoration(
                        //     labelText: "Search Captain by Name or Email",
                        //     prefixIcon: const Icon(Icons.search),
                        //     suffixIcon: controller.selectedCaptain != null
                        //         ? IconButton(
                        //             icon: const Icon(Icons.clear),
                        //             onPressed: controller.clearCaptainSelection,
                        //           )
                        //         : null,
                        //   ),
                        //   controller: controller.captainController,
                        //   onChanged: controller.filterUsers,
                        //   onTap: () => controller.showUserList = true,
                        // ),

                        // Display User List
                        if (controller.showUserList)
                          SizedBox(
                            height: 400,
                            child: ListView.builder(
                              itemCount: controller.filteredUsersList.length,
                              itemBuilder: (context, index) {
                                var user = controller.filteredUsersList[index];

                                return ListTile(
                                  title: Text(
                                    user['name']!,
                                    style: inputTextStyle,
                                  ),
                                  subtitle: Text(
                                    user['email']!,
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      color: AppColors.gray,
                                    ),
                                  ),
                                  onTap: () {
                                    controller.selectCaptain(user);
                                    controller.showUserList = false;
                                  },
                                  selected:
                                      controller.selectedCaptain?['email'] ==
                                          user['email'],
                                  selectedTileColor:
                                      Colors.blue.withOpacity(0.2),
                                );
                              },
                            ),
                          ),

                        // Submit Button
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }
}

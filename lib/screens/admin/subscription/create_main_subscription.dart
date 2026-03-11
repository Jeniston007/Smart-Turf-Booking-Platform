import 'package:turf/screens/admin/subscription/subscription_service.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/textform_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CreateMainSubscription extends StatefulWidget {
  const CreateMainSubscription({super.key});

  @override
  State<CreateMainSubscription> createState() => _CreateMainSubscriptionState();
}

class _CreateMainSubscriptionState extends State<CreateMainSubscription> {
  final _subsFormKey = GlobalKey<FormState>();
  final TextEditingController subsController = TextEditingController();
  final TextEditingController featureController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final MainSubscriptionService mainSubscriptionService =
      MainSubscriptionService();
  List subscriptionFeats = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              const SizedBox(
                height: 20,
              ),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Row(
                  spacing: 16,
                  children: [
                    const BackButtonWidget(),
                    Text(
                      'Create Subscription',
                      style: CustomTextStyle.bodyLarge(context).copyWith(
                          color: Theme.of(context).colorScheme.secondary,
                          fontWeight: FontWeight.bold),
                    )
                  ],
                ),
              ),
              const SizedBox(
                height: 16,
              ),
              Form(
                key: _subsFormKey,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: BuildTextFormField(
                        controller: subsController,
                        labelText: 'Subscription name',
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        isValidate: false,
                        validatorText: 'Required Subscription name',
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: BuildTextFormField(
                        controller: priceController,
                        labelText: 'Subscription price',
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        isValidate: false,
                        validatorText: 'Required Subscription price',
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Row(
                        children: [
                          Text(
                            'Features',
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              color: Theme.of(context).colorScheme.secondary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () {
                              setState(() {
                                if (featureController.text.trim().isNotEmpty) {
                                  subscriptionFeats
                                      .add(featureController.text.trim());
                                  featureController.clear();
                                }
                              });
                            },
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                    ),
                    ListView.builder(
                      shrinkWrap: true,
                      itemCount: subscriptionFeats.length,
                      itemBuilder: (context, index) {
                        return ListTile(
                          title: Text(subscriptionFeats[index]),
                          trailing: IconButton(
                            onPressed: () {
                              setState(() {
                                subscriptionFeats.removeAt(index);
                              });
                            },
                            icon: const Icon(
                              Icons.delete,
                              color: AppColors.red,
                            ),
                          ),
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: BuildTextFormField(
                        controller: featureController,
                        labelText: 'Features',
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        isValidate: false,
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    GradientButton(
                      onPressed: () {
                        if (subsController.text.isEmpty ||
                            priceController.text.isEmpty) {
                          Get.snackbar('Error',
                              'Please enter subscription name or price',
                              backgroundColor:
                                  Theme.of(context).colorScheme.error,
                              snackPosition: SnackPosition.BOTTOM);
                          return;
                        }
                        mainSubscriptionService.createSubscription(
                            subsName: subsController.text.trim(),
                            subsPrice: num.parse(priceController.text.trim()),
                            features: subscriptionFeats);
                        Get.back();
                      },
                      widget: Text(
                        'Create Subscription',
                        style: CustomTextStyle.bodyMedium(context).copyWith(
                          color: Theme.of(context).colorScheme.surface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

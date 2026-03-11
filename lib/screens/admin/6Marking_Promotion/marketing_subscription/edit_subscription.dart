import 'package:turf/screens/admin/6Marking_Promotion/marketing_subscription/service.dart';
import 'package:turf/theme/app_color.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../theme/app_text_theme.dart';
import '../../../../theme/gradiant_elevated_button.dart';
import '../../../../widgets/back_button.dart';
import '../../../../widgets/textform_field.dart';

class EditMarketingSubscriptionScreen extends StatefulWidget {
  const EditMarketingSubscriptionScreen(
      {super.key, required this.subsDocId, required this.subsName});

  final String? subsDocId;
  final String subsName;

  @override
  State<EditMarketingSubscriptionScreen> createState() =>
      _EditMarketingSubscriptionScreenState();
}

class _EditMarketingSubscriptionScreenState
    extends State<EditMarketingSubscriptionScreen> {
  final _subsEditFormKey = GlobalKey<FormState>();
  final TextEditingController subsController = TextEditingController();
  final TextEditingController featsController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final MarketingSubscriptionService _marketingSubscriptionService =
      MarketingSubscriptionService();
  List subscriptionFeats = [];
  bool isLoading = false;

  Future<void> getSubscriptionData() async {
    try {
      isLoading = true;
      final subsData = await _marketingSubscriptionService
          .getSubscriptionData(widget.subsDocId!);
      if (subsData != null) {
        setState(() {
          subsController.text = subsData['subscription_name'] ?? '';
          subscriptionFeats = subsData['features'] ?? [];
          priceController.text = subsData['price'].toString() as String? ?? '';
        });
      }
      isLoading = false;
    } catch (e) {
      isLoading = false;
      if (kDebugMode) {
        print('Error fetching subscription data: $e');
      }
    }
  }

  @override
  void initState() {
    super.initState();
    getSubscriptionData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(
                      height: 40,
                    ),
                    Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Row(
                          spacing: 16,
                          children: [
                            const BackButtonWidget(),
                            Text(
                              'Edit ${widget.subsName} Subscription',
                              style: CustomTextStyle.bodyLarge(context)
                                  .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .secondary,
                                      fontWeight: FontWeight.bold),
                            )
                          ],
                        )),
                    const SizedBox(
                      height: 16,
                    ),
                    Form(
                        key: _subsEditFormKey,
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: BuildTextFormField(
                                controller: subsController,
                                labelText: 'Subscription name',
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                isValidate: false,
                                validatorText: 'Required Subscription name',
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: BuildTextFormField(
                                controller: priceController,
                                labelText: 'Subscription price',
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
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
                                    style: CustomTextStyle.bodyMedium(context)
                                        .copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .secondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    onPressed: () {
                                      setState(() {
                                        featsController.text.isNotEmpty
                                            ? subscriptionFeats.add(
                                                featsController.text.trim())
                                            : null;
                                        featsController.clear();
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
                                controller: featsController,
                                labelText: 'Features',
                                autovalidateMode:
                                    AutovalidateMode.onUserInteraction,
                                isValidate: false,
                              ),
                            ),
                            const SizedBox(
                              height: 20,
                            ),
                            GradientButton(
                                onPressed: () {
                                  if (subsController.text.isEmpty) {
                                    Get.snackbar('Error',
                                        'Please enter subscription name',
                                        backgroundColor: Colors.red[300],
                                        snackPosition: SnackPosition.BOTTOM);
                                    return;
                                  }
                                  _marketingSubscriptionService
                                      .updateSubscription(
                                          subsId: widget.subsDocId!,
                                          subsName: subsController.text.trim(),
                                          subsPrice: num.parse(
                                              priceController.text.trim()),
                                          features: subscriptionFeats);
                                },
                                widget: Text(
                                  'Edit Subscription',
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .surface),
                                )),
                          ],
                        ))
                  ],
                ),
              ),
      ),
    );
  }
}

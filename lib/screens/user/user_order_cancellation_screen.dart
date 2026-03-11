import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/theme_handler.dart';
import 'package:turf/widgets/back_button.dart';
import 'package:turf/widgets/scaffold_gradient.dart';
import 'package:flutter/material.dart';

class UserOrderCancellationScreen extends StatefulWidget {
  const UserOrderCancellationScreen({super.key});

  @override
  State<UserOrderCancellationScreen> createState() =>
      _UserOrderCancellationScreenState();
}

class _UserOrderCancellationScreenState
    extends State<UserOrderCancellationScreen> {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(gradient: scaffoldGradient(context)),
      child: Column(
        children: [
          const SizedBox(height: 50),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                const BackButtonWidget(color: AppColors.white),
                const SizedBox(width: 10),
                Text(
                  'Order Cancellation',
                  overflow: TextOverflow.ellipsis,
                  style: CustomTextStyle.titleMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Container(
                              width: double.infinity,
                              height: 20,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: ThemeHandler.aprimaryColorWithAlpha(
                                    context),
                              ),
                              child: Icon(
                                Icons.sports_soccer,
                                size: 20,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(
                                  height: 10,
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Turf Name',
                                        style:
                                            CustomTextStyle.titleMedium(context)
                                                .copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      'Turf Name',
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        color: AppColors.gray,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Sports Name',
                                  style: CustomTextStyle.bodySmall(context)
                                      .copyWith(
                                    color: AppColors.gray,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Timings: 5:00 PM - 7:00 PM',
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Price - ₹149',
                                  style: CustomTextStyle.bodySmall(context)
                                      .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Card(
                        color: AppColors.red, // Set the background color to red
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            'Cancelled',
                            style: CustomTextStyle.bodyMedium(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),
              const SizedBox(
                height: 10,
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Container(
                              width: MediaQuery.of(context).size.width * 0.2,
                              height: MediaQuery.of(context).size.height * 0.1,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: ThemeHandler.aprimaryColorWithAlpha(
                                    context),
                              ),
                              child: Icon(
                                Icons.sports_soccer,
                                size: 30,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(
                                  height: 10,
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Turf Name',
                                        style:
                                            CustomTextStyle.titleMedium(context)
                                                .copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      'Turf Name',
                                      style: CustomTextStyle.bodyMedium(context)
                                          .copyWith(
                                        color: AppColors.gray,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Sports Name',
                                  style: CustomTextStyle.bodySmall(context)
                                      .copyWith(
                                    color: AppColors.gray,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Timings: 5:00 PM - 7:00 PM',
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Price - ₹149',
                                  style: CustomTextStyle.bodyMedium(context)
                                      .copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Card(
                            color: AppColors.darkBlue,
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                'Refunded',
                                style: CustomTextStyle.bodyMedium(context)
                                    .copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              // Show a dialog or popup when the button is clicked
                              showDialog(
                                context: context,
                                builder: (BuildContext context) {
                                  return AlertDialog(
                                    backgroundColor:
                                        ThemeHandler.aprimaryColorWithAlpha(
                                            context),
                                    title: Text(
                                      'Refund Status',
                                      style: CustomTextStyle.titleLarge(context)
                                          .copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Initiation',
                                                style:
                                                    CustomTextStyle.titleMedium(
                                                            context)
                                                        .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(
                                              '26/01/2024 4:00pm',
                                              style:
                                                  CustomTextStyle.titleMedium(
                                                          context)
                                                      .copyWith(
                                                color: AppColors.gray,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(
                                          height: 10,
                                        ),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Status',
                                                style:
                                                    CustomTextStyle.titleMedium(
                                                            context)
                                                        .copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .surface,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(
                                              'Completed',
                                              style:
                                                  CustomTextStyle.titleMedium(
                                                          context)
                                                      .copyWith(
                                                color: AppColors.green,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () {
                                          Navigator.of(context).pop();
                                        },
                                        child: Text(
                                          'Close',
                                          style: CustomTextStyle.titleMedium(
                                                  context)
                                              .copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .surface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              );
                            },
                            child: Text(
                              'Check Progress',
                              style:
                                  CustomTextStyle.bodyMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          )
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

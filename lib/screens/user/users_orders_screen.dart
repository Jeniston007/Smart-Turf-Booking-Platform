import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';

class UserOrdersScreen extends StatefulWidget {
  const UserOrdersScreen({super.key});

  @override
  State<UserOrdersScreen> createState() => _UserOrdersScreenState();
}

class _UserOrdersScreenState extends State<UserOrdersScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Your Orders',
          style: CustomTextStyle.titleLarge(context)
              .copyWith(fontWeight: FontWeight.bold, color: AppColors.white),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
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
                            width: MediaQuery.of(context).size.width * 0.1,
                            height: MediaQuery.of(context).size.height * 0.1,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: Colors.grey[500],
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
                                  SizedBox(
                                    width: 200,
                                    child: Flexible(
                                      child: Tooltip(
                                        message: ('Turfname'),
                                        child: Text(
                                          'Turf Name',
                                          style: CustomTextStyle.titleLarge(
                                                  context)
                                              .copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'Turf Name',
                                    style: CustomTextStyle.titleSmall(context)
                                        .copyWith(
                                      color: AppColors.gray,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Sports Name',
                                style:
                                    CustomTextStyle.bodySmall(context).copyWith(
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
                              const SizedBox(height: 2),
                              SizedBox(
                                width: 200,
                                child: Flexible(
                                  child: Text(
                                    'Address of Turf',
                                    style: CustomTextStyle.bodySmall(context)
                                        .copyWith(
                                            color: AppColors.gray,
                                            overflow: TextOverflow.ellipsis),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    Text(
                      'You saved ₹149 from super coin',
                      style: CustomTextStyle.bodySmall(context).copyWith(
                        color: AppColors.green,
                      ),
                    ),
                  ],
                ),
              ),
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
                              color: Colors.grey[500],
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
                                  SizedBox(
                                    width: 200,
                                    child: Flexible(
                                      child: Tooltip(
                                        message: ('Turfname'),
                                        child: Text(
                                          'Turf Name',
                                          style: CustomTextStyle.titleLarge(
                                                  context)
                                              .copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'Turf Name',
                                    style: CustomTextStyle.titleSmall(context)
                                        .copyWith(
                                      color: AppColors.gray,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Sports Name',
                                style:
                                    CustomTextStyle.bodySmall(context).copyWith(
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
                              const SizedBox(height: 2),
                              SizedBox(
                                width: 200,
                                child: Flexible(
                                  child: Text(
                                    'Address of Turf',
                                    style: CustomTextStyle.bodySmall(context)
                                        .copyWith(
                                            color: AppColors.gray,
                                            overflow: TextOverflow.ellipsis),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    Text(
                      'You saved ₹149 from super coin',
                      style: CustomTextStyle.bodySmall(context).copyWith(
                        color: AppColors.green,
                      ),
                    ),
                  ],
                ),
              ),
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
                              color: Colors.grey[500],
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
                                  SizedBox(
                                    width: 200,
                                    child: Flexible(
                                      child: Tooltip(
                                        message: ('Turfname'),
                                        child: Text(
                                          'Turf Name',
                                          style: CustomTextStyle.titleLarge(
                                                  context)
                                              .copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'Turf Name',
                                    style: CustomTextStyle.titleSmall(context)
                                        .copyWith(
                                      color: AppColors.gray,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Sports Name',
                                style:
                                    CustomTextStyle.bodySmall(context).copyWith(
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
                              const SizedBox(height: 2),
                              SizedBox(
                                width: 200,
                                child: Flexible(
                                  child: Text(
                                    'Address of Turf',
                                    style: CustomTextStyle.bodySmall(context)
                                        .copyWith(
                                            color: AppColors.gray,
                                            overflow: TextOverflow.ellipsis),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    Text(
                      'You saved ₹149 from super coin',
                      style: CustomTextStyle.bodySmall(context).copyWith(
                        color: AppColors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

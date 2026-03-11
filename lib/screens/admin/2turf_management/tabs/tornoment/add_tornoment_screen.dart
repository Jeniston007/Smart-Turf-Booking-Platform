// ignore_for_file: use_build_context_synchronously, must_be_immutable, library_private_types_in_public_api

import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/tournoment_temp.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/tour_services/tour_service.dart';
import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class AddTournamentScreen extends StatefulWidget {
  String turfId;
  AddTournamentScreen({super.key, required this.turfId});
  @override
  _AddTournamentScreenState createState() => _AddTournamentScreenState();
}

class _AddTournamentScreenState extends State<AddTournamentScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController tourNameController = TextEditingController();
  final TextEditingController tourDescriptionController =
      TextEditingController();
  final TextEditingController organizedByController = TextEditingController();
  final TextEditingController tourSportController = TextEditingController();
  final TextEditingController tourRulesController = TextEditingController();
  final TextEditingController tourPlaceTypeController = TextEditingController();
  final TextEditingController tourBookingDateStartController =
      TextEditingController();
  final TextEditingController tourBookingDateEndController =
      TextEditingController();
  final TextEditingController tourStartDateController = TextEditingController();
  final TextEditingController tourStartTimeController = TextEditingController();
  final TextEditingController tourPlayerAgeGroupController =
      TextEditingController();
  final TextEditingController tourTeamCountController = TextEditingController();
  final TextEditingController tourTeamSizeController = TextEditingController();
  final TextEditingController priceOneController = TextEditingController();
  final TextEditingController priceTwoController = TextEditingController();
  final TextEditingController priceThreeController = TextEditingController();
  final TextEditingController pricePoolController = TextEditingController();
  final TextEditingController tourEntryFeePerTeamController =
      TextEditingController();
  bool isStarted = false;
  bool isEnded = false;

  bool showSportDetails = false;
  bool showSporttimeDetails = false;
  bool showTeamDetails = false;
  bool showTimeDetails = false;
  bool showPriceDetails = false;
  TournamentService tournamentService = TournamentService();
  void _saveTournament() async {
    if (_formKey.currentState!.validate()) {
      Tournament tournament = Tournament(
        turfId: widget.turfId,
        tourBanners: [],
        tourName: tourNameController.text,
        tourDescription: tourDescriptionController.text,
        tourRules: tourRulesController.text,
        tourSport: tourSportController.text,
        tourPlaceType: tourPlaceTypeController.text,
        organizedBy: organizedByController.text,
        tourBookingDateStart: Timestamp.fromDate(
            DateTime.parse(tourBookingDateStartController.text)),
        tourBookingDateEnd: Timestamp.fromDate(
            DateTime.parse(tourBookingDateEndController.text)),
        tourStartDate:
            Timestamp.fromDate(DateTime.parse(tourStartDateController.text)),
        tourStartTime: tourStartTimeController.text,
        tourPlayerAgeGroup: tourPlayerAgeGroupController.text,
        tourTeamCount: int.parse(tourTeamCountController.text),
        tourTeamSize: int.parse(tourTeamSizeController.text),
        tourEntryFeePerTeam: double.parse(tourEntryFeePerTeamController.text),
        isstarted: false,
        isended: false,
        priceOne: priceOneController.text,
        priceTwo: priceTwoController.text,
        priceThree: priceThreeController.text,
        totalPricePool: pricePoolController.text,
      );
      await tournamentService
          .createTournament(tournament)
          .whenComplete(() => Navigator.pop(context));
    }
  }

  Future<void> _selectDate(
      BuildContext context, TextEditingController controller) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _selectTime(
      BuildContext context, TextEditingController controller) async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        controller.text = picked.format(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final inputTextStyle = CustomTextStyle.bodyLarge(context)
        .copyWith(color: Theme.of(context).colorScheme.onSurface);
    return Scaffold(
      appBar: AppBar(
          backgroundColor: AppColors.tertiary3,
          leading: const BackButton(
            color: Colors.white,
          ),
          title: Text(
            'Add Tournament',
            style: CustomTextStyle.titleMedium(context).copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          )),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const SizedBox(height: 16),
              TextFormField(
                controller: tourNameController,
                style: inputTextStyle,
                decoration: const InputDecoration(labelText: 'Tournament Name'),
                validator: (value) => value!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                style: inputTextStyle,
                controller: tourDescriptionController,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                style: inputTextStyle,
                controller: organizedByController,
                decoration: const InputDecoration(labelText: 'Organized By'),
              ),
              const SizedBox(height: 16),

              // Sport Details Section
              ListTile(
                title: const Text('Sport Details',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                trailing: Icon(showSportDetails
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down),
                onTap: () =>
                    setState(() => showSportDetails = !showSportDetails),
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 300),
                firstChild: Container(),
                secondChild: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    spacing: 20,
                    children: [
                      TextFormField(
                        style: inputTextStyle,
                        controller: tourSportController,
                        decoration: const InputDecoration(labelText: 'Sport'),
                      ),
                      TextFormField(
                        style: inputTextStyle,
                        controller: tourRulesController,
                        maxLines: 5,
                        decoration: const InputDecoration(labelText: 'Rules'),
                      ),
                      TextFormField(
                        style: inputTextStyle,
                        controller: tourPlaceTypeController,
                        decoration:
                            const InputDecoration(labelText: 'Place Type'),
                      ),
                    ],
                  ),
                ),
                crossFadeState: showSportDetails
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
              ),

              const SizedBox(height: 16),
              ListTile(
                title: const Text('Timing Details',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                trailing: Icon(showTimeDetails
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down),
                onTap: () => setState(() => showTimeDetails = !showTimeDetails),
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 300),
                firstChild: Container(),
                secondChild: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Wrap(
                    runSpacing: 20,
                    spacing: 20,
                    direction: Axis.horizontal,
                    children: [
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: tourBookingDateStartController,
                          readOnly: true,
                          decoration: const InputDecoration(
                              labelText: 'Booking Start Date'),
                          onTap: () => _selectDate(
                              context, tourBookingDateStartController),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: tourBookingDateEndController,
                          readOnly: true,
                          decoration: const InputDecoration(
                              labelText: 'Booking End Date'),
                          onTap: () => _selectDate(
                              context, tourBookingDateEndController),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: tourStartDateController,
                          readOnly: true,
                          decoration: const InputDecoration(
                              labelText: 'Tournament Start Date'),
                          onTap: () =>
                              _selectDate(context, tourStartDateController),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: tourStartTimeController,
                          readOnly: true,
                          decoration: const InputDecoration(
                              labelText: 'Tournament Start Time'),
                          onTap: () =>
                              _selectTime(context, tourStartTimeController),
                        ),
                      ),
                    ],
                  ),
                ),
                crossFadeState: showTimeDetails
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
              ),
              // Team and Player Details
              ListTile(
                title: const Text('Team & Player Details',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                trailing: Icon(showTeamDetails
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down),
                onTap: () => setState(() => showTeamDetails = !showTeamDetails),
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 300),
                firstChild: Container(),
                secondChild: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Wrap(
                    spacing: 20,
                    runSpacing: 20,
                    direction: Axis.horizontal,
                    children: [
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: tourPlayerAgeGroupController,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration: const InputDecoration(
                              labelText: 'Player Age Group'),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: tourTeamCountController,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration: const InputDecoration(
                              labelText: 'Number of Teams'),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: tourTeamSizeController,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration:
                              const InputDecoration(labelText: 'Team Size'),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: tourEntryFeePerTeamController,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration: const InputDecoration(
                              labelText: 'Entry Fee per Team'),
                        ),
                      ),
                    ],
                  ),
                ),
                crossFadeState: showTeamDetails
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
              ),
              ListTile(
                title: const Text('Price Details',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                trailing: Icon(showPriceDetails
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down),
                onTap: () =>
                    setState(() => showPriceDetails = !showPriceDetails),
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 300),
                firstChild: Container(),
                secondChild: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Wrap(
                    spacing: 20,
                    runSpacing: 20,
                    direction: Axis.horizontal,
                    children: [
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: priceOneController,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration:
                              const InputDecoration(labelText: '1st Place'),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: priceTwoController,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration:
                              const InputDecoration(labelText: '2nd Place'),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: priceThreeController,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration:
                              const InputDecoration(labelText: '3rd Place'),
                        ),
                      ),
                      SizedBox(
                        width: 200,
                        child: TextFormField(
                          style: inputTextStyle,
                          controller: pricePoolController,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          decoration:
                              const InputDecoration(labelText: 'Price Pool'),
                        ),
                      ),
                    ],
                  ),
                ),
                crossFadeState: showPriceDetails
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
              ),

              const SizedBox(height: 16),

              const SizedBox(height: 20),
              Row(
                children: [
                  SizedBox(
                    height: 40,
                    child: GradientButton(
                      onPressed: _saveTournament,
                      widget: const Text('Save Tournament'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

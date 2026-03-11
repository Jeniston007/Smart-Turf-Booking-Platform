// ignore_for_file: library_private_types_in_public_api

import 'package:turf/screens/admin/2turf_management/tabs/tornoment/templated_tour/match_templdate.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/matching_module/match_service.dart';
import 'package:turf/screens/admin/2turf_management/tabs/tornoment/details_controller/tournament_tab_controller.dart';
import 'package:turf/theme/gradiant_elevated_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class MatchTemplateAddUpdateScreen extends StatefulWidget {
  final String tourid;
  final MatchTemplateService matchService;
  final MatchTemplate? matchTemplate;

  const MatchTemplateAddUpdateScreen({
    super.key,
    required this.tourid,
    required this.matchService,
    this.matchTemplate,
  });

  @override
  _MatchTemplateAddUpdateScreenState createState() =>
      _MatchTemplateAddUpdateScreenState();
}

class _MatchTemplateAddUpdateScreenState
    extends State<MatchTemplateAddUpdateScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController matchNameController;
  late TextEditingController matchStartTimeController;
  late TextEditingController matchEndTimeController;
  String? selectedTeamOne;
  String? selectedTeamTwo;
  Timestamp? startTime;
  Timestamp? endTime;

  TournamentTabController matchTeamController =
      Get.find<TournamentTabController>();

  @override
  void initState() {
    super.initState();
    matchNameController =
        TextEditingController(text: widget.matchTemplate?.matchName ?? '');

    startTime = widget.matchTemplate?.startTime ?? Timestamp.now();
    endTime = widget.matchTemplate?.endTime ?? Timestamp.now();

    matchStartTimeController = TextEditingController(
      text: DateFormat('hh:mm a').format(startTime!.toDate()),
    );
    matchEndTimeController = TextEditingController(
      text: DateFormat('hh:mm a').format(endTime!.toDate()),
    );

    selectedTeamOne = widget.matchTemplate?.teamOnename;
    selectedTeamTwo = widget.matchTemplate?.teamTwoname;
  }

  Future<bool> isMatchNameExists(String matchName, String tournamentId) async {
    final querySnapshot = await FirebaseFirestore.instance
        .collection('Tournaments')
        .doc(tournamentId)
        .collection('Matches')
        .where('match_name', isEqualTo: matchName)
        .get();

    return querySnapshot.docs.isNotEmpty; // Returns true if match exists
  }

  Future<void> _selectTime(BuildContext context,
      TextEditingController controller, bool isStartTime) async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
          isStartTime ? startTime!.toDate() : endTime!.toDate()),
    );
    if (picked != null) {
      DateTime now = DateTime.now();
      DateTime selectedDateTime = DateTime(
        now.year,
        now.month,
        now.day,
        picked.hour,
        picked.minute,
      );

      setState(() {
        controller.text = DateFormat('hh:mm a').format(selectedDateTime);
        if (isStartTime) {
          startTime = Timestamp.fromDate(selectedDateTime);
        } else {
          endTime = Timestamp.fromDate(selectedDateTime);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(
              widget.matchTemplate == null ? 'Add Match' : 'Update Match')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            spacing: 10,
            children: [
              TextFormField(
                controller: matchNameController,
                decoration: const InputDecoration(labelText: 'Match Name'),
                validator: (value) =>
                    value!.isEmpty ? 'Enter Match Name' : null,
              ),
              const SizedBox(
                height: 10,
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 20,
                children: [
                  Obx(() {
                    return SizedBox(
                      width: 200,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedTeamOne,
                        decoration:
                            const InputDecoration(labelText: 'Team One'),
                        items: matchTeamController.listofTeams
                            .map((team) => DropdownMenuItem(
                                  value: team.teamName,
                                  child: Text(team.teamName),
                                ))
                            .toList(),
                        onChanged: (value) {
                          setState(() => selectedTeamOne = value);
                        },
                        validator: (value) =>
                            value == null ? 'Select Team One' : null,
                      ),
                    );
                  }),
                  const Text("V/S"),
                  Obx(() {
                    return SizedBox(
                      width: 200,
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedTeamTwo,
                        decoration:
                            const InputDecoration(labelText: 'Team Two'),
                        items: matchTeamController.listofTeams
                            .map((team) => DropdownMenuItem(
                                  value: team.teamName,
                                  child: Text(team.teamName),
                                ))
                            .toList(),
                        onChanged: (value) {
                          setState(() => selectedTeamTwo = value);
                        },
                        validator: (value) =>
                            value == null ? 'Select Team Two' : null,
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(
                height: 10,
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 20,
                children: [
                  SizedBox(
                    width: 200,
                    child: TextFormField(
                      controller: matchStartTimeController,
                      readOnly: true,
                      decoration:
                          const InputDecoration(labelText: 'Match Start Time'),
                      onTap: () =>
                          _selectTime(context, matchStartTimeController, true),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 200,
                    child: TextFormField(
                      controller: matchEndTimeController,
                      readOnly: true,
                      decoration:
                          const InputDecoration(labelText: 'Match End Time'),
                      onTap: () =>
                          _selectTime(context, matchEndTimeController, false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              GradientButton(
                onPressed: () async {
                  bool exists = await isMatchNameExists(
                      matchNameController.text, widget.tourid);
                  if (!exists) {
                    if (selectedTeamOne != selectedTeamTwo) {
                      if (_formKey.currentState!.validate()) {
                        MatchTemplate match = MatchTemplate(
                            id: widget.matchTemplate?.id ?? '',
                            matchName: matchNameController.text,
                            teamOnename: selectedTeamOne ?? '',
                            teamTwoname: selectedTeamTwo ?? '',
                            startTime: startTime!,
                            endTime: endTime!,
                            winner: '',
                            loser: '',
                            teamOneScore: '0',
                            teamTwoScore: '0',
                            isEnded: false,
                            isStarted: false);
                        if (widget.matchTemplate == null) {
                          await widget.matchService.addMatchTemplate(match);
                        } else {
                          await widget.matchService.updateMatchTemplate(
                              widget.matchTemplate!.id, match);
                        }
                        Get.back();
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('❌ Select a different Teams ')),
                      );
                    }
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('❌ Match name must be unique ')),
                    );
                  }
                },
                widget: Text(widget.matchTemplate == null
                    ? 'Add Match'
                    : 'Update Match'),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextFields() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 20,
          children: [
            SizedBox(
              width: 300,
              child: TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Match Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a match name';
                    }
                    return null;
                  }),
            ),
            Wrap(
              spacing: 20,
              runSpacing: 20,
              children: [
                SizedBox(
                  width: 300,
                  child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Match Team Two',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a match name';
                        }
                        return null;
                      }),
                ),
                SizedBox(
                  width: 300,
                  child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Match Team Two',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a match name';
                        }
                        return null;
                      }),
                )
              ],
            )
          ]),
    );
  }
}

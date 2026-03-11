import 'package:turf/theme/app_color.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BuildDropDown extends StatelessWidget {
  const BuildDropDown(
      {super.key,
      required this.labelText,
      required this.selectedType,
      required this.autovalidateMode,
      required this.userTypes,
      required this.onChanged,
      this.validatorText});

  final String labelText;
  final String selectedType;
  final AutovalidateMode autovalidateMode;
  final List<String> userTypes;
  final ValueChanged onChanged;
  final String? validatorText;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      style: CustomTextStyle.bodyMedium(context).copyWith(
        color: Theme.of(context).colorScheme.onSurface,
      ),
      autovalidateMode: autovalidateMode,
      borderRadius: BorderRadius.circular(20),
      decoration: InputDecoration(
        labelText: labelText,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15.0),
          borderSide: const BorderSide(
            color: AppColors.secondary,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(
            color: AppColors.secondary,
          ),
          borderRadius: BorderRadius.circular(15.0),
        ),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
      ),
      initialValue: selectedType.isNotEmpty ? selectedType : null,
      items: userTypes.map((String type) {
        return DropdownMenuItem<String>(
          value: type,
          child: Text(
            type,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        );
      }).toList(),
      onChanged: onChanged,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return validatorText;
        }
        return null;
      },
    );
  }
}

class BuildTextFormField extends StatelessWidget {
  const BuildTextFormField(
      {super.key,
      required this.controller,
      required this.labelText,
      required this.autovalidateMode,
      this.validatorText,
      required this.isValidate,
      this.keyboardType,
      this.readOnly,
      this.inputFormatters,
      this.onTap,
      this.validator});

  final TextEditingController controller;

  final String labelText;
  final String? validatorText;
  final AutovalidateMode autovalidateMode;
  final FormFieldValidator? validator;
  final bool? readOnly;
  final bool isValidate;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final void Function()? onTap;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      style: CustomTextStyle.bodyMedium(context).copyWith(
        color: Theme.of(context).colorScheme.onSurface,
      ),
      autovalidateMode: autovalidateMode,
      controller: controller,
      readOnly: readOnly ?? false,
      inputFormatters: inputFormatters,
      onTap: onTap,
      keyboardType: keyboardType,
      decoration: InputDecoration(label: Text(labelText)),
      validator: isValidate
          ? validator
          : (value) {
              if (value == null || value.isEmpty) {
                return validatorText;
              }
              return null;
            },
    );
  }
}

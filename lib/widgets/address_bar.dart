import 'package:flutter/material.dart';

/// شريط العنوان: حقل نص للرابط أو البحث.
class AddressBar extends StatelessWidget {
  const AddressBar({
    super.key,
    required this.controller,
    required this.onSubmitted,
    required this.focusNode,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      textInputAction: TextInputAction.go,
      keyboardType: TextInputType.url,
      decoration: const InputDecoration(
        hintText: 'ابحث أو اكتب رابط…',
        prefixIcon: Icon(Icons.public),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
      onSubmitted: onSubmitted,
    );
  }
}
